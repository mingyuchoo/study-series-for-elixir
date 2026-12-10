defmodule Core.Agent.SupervisorAgent do
  @moduledoc """
  Supervisor 에이전트 GenServer.

  사용자 요청을 분석하고 적절한 Worker에게 작업을 전달합니다.
  Worker의 결과를 수집하여 사용자에게 응답합니다.
  새로운 사용자의 경우 능동적으로 프로필 정보를 수집합니다.
  """

  use GenServer
  require Logger

  alias Core.Agent.{GroupChat, MemoryManager, WorkerAgent}
  alias Core.Contexts.{Agents, Conversations}
  alias Core.Repo
  alias Core.Schema.{Agent, Conversation, Message}

  defstruct [
    :agent_id,
    :agent,
    :conversation_id,
    :user_id,
    :worker_agents,
    profile_state: :idle,
    partial_profile: %{}
  ]

  @doc """
  SupervisorAgent 프로세스를 시작합니다.

  ## Options

    - `:agent_id` - Supervisor 에이전트 ID (필수)
    - `:conversation_id` - 대화 ID (필수)
  """
  def start_link(opts) do
    agent_id = Keyword.fetch!(opts, :agent_id)
    conversation_id = Keyword.fetch!(opts, :conversation_id)

    GenServer.start_link(__MODULE__, {agent_id, conversation_id},
      name: via_tuple(conversation_id)
    )
  end

  @doc """
  Supervisor에게 사용자 메시지를 전달합니다.

  ## Parameters

    - `conversation_id` - 대화 ID
    - `user_message` - 사용자 메시지

  ## Returns

    - `{:ok, response}` - 성공 시 응답
    - `{:error, reason}` - 실패 시 오류 원인
  """
  def chat(conversation_id, user_message) do
    GenServer.call(via_tuple(conversation_id), {:chat, user_message}, 180_000)
  end

  @doc """
  Supervisor에게 스트리밍 모드로 사용자 메시지를 전달합니다.

  ## Parameters

    - `conversation_id` - 대화 ID
    - `user_message` - 사용자 메시지
    - `liveview_pid` - 스트리밍 청크를 수신할 LiveView 프로세스 PID

  ## Returns

    - `{:ok, response}` - 성공 시 최종 응답
    - `{:error, reason}` - 실패 시 오류 원인
  """
  def stream_chat(conversation_id, user_message, liveview_pid) do
    GenServer.call(
      via_tuple(conversation_id),
      {:stream_chat, user_message, liveview_pid},
      180_000
    )
  end

  def resume_chat(conversation_id, run_id, liveview_pid) do
    GenServer.call(via_tuple(conversation_id), {:resume_run, run_id, liveview_pid}, 180_000)
  end

  @impl true
  def init({agent_id, conversation_id}) do
    case Agents.get_agent(agent_id) do
      nil ->
        {:stop, {:error, :agent_not_found}}

      %Agent{type: :supervisor} = agent ->
        conversation = Repo.get!(Conversation, conversation_id)
        worker_agents_data = Agents.list_workers()

        worker_agents = start_workers(worker_agents_data)

        {profile_state, partial_profile} = init_profile_state(conversation.user_id)

        state = %__MODULE__{
          agent_id: agent_id,
          agent: agent,
          conversation_id: conversation_id,
          user_id: conversation.user_id,
          worker_agents: worker_agents,
          profile_state: profile_state,
          partial_profile: partial_profile
        }

        Logger.info("SupervisorAgent started: #{agent.name} for conversation #{conversation_id}")

        Logger.info(
          "Available workers: #{inspect(Enum.map(worker_agents, fn {a, _} -> a.name end))}"
        )

        {:ok, state}

      %Agent{type: type} ->
        {:stop, {:error, {:invalid_agent_type, type}}}
    end
  end

  @impl true
  def handle_call({:chat, user_message}, _from, state) do
    Logger.info("SupervisorAgent received message: #{user_message}")

    case state.profile_state do
      :idle ->
        case check_and_start_profile_collection(state) do
          {:collecting, new_state, greeting} ->
            save_user_message(state.conversation_id, user_message)

            save_message(state.conversation_id, %{
              role: :assistant,
              content: greeting,
              agent_id: state.agent_id
            })

            {:reply, {:ok, greeting}, new_state}

          {:complete, _state} ->
            process_normal_message(state, user_message)
        end

      collecting_state
      when collecting_state in [:collecting_user_name, :collecting_agent_name, :collecting_city] ->
        process_profile_response(state, user_message)

      :complete ->
        process_normal_message(state, user_message)
    end
  end

  @impl true
  def handle_call({:stream_chat, user_message, liveview_pid}, _from, state) do
    Logger.info("SupervisorAgent received streaming message: #{user_message}")

    case state.profile_state do
      :idle ->
        case check_and_start_profile_collection(state) do
          {:collecting, new_state, greeting} ->
            save_user_message(state.conversation_id, user_message)

            save_message(state.conversation_id, %{
              role: :assistant,
              content: greeting,
              agent_id: state.agent_id
            })

            notify_stream_complete(liveview_pid, state.conversation_id, greeting)
            {:reply, {:ok, greeting}, new_state}

          {:complete, _state} ->
            process_streaming_message(state, user_message, liveview_pid)
        end

      collecting_state
      when collecting_state in [:collecting_user_name, :collecting_agent_name, :collecting_city] ->
        process_profile_response(state, user_message, liveview_pid)

      :complete ->
        process_streaming_message(state, user_message, liveview_pid)
    end
  end

  @impl true
  def handle_call({:resume_run, run_id, liveview_pid}, _from, state) do
    worker_agents = refresh_worker_agents(state.worker_agents)

    result =
      GroupChat.resume(
        %{
          supervisor: state.agent,
          workers: worker_agents,
          conversation_id: state.conversation_id,
          user_id: state.user_id,
          user_request: "",
          liveview_pid: liveview_pid
        },
        run_id
      )

    case result do
      {:ok, answer} -> notify_stream_complete(liveview_pid, state.conversation_id, answer)
      _ -> :ok
    end

    {:reply, result, %{state | worker_agents: worker_agents}}
  end

  defp notify_stream_complete(liveview_pid, conversation_id, response)
       when is_pid(liveview_pid) do
    send(liveview_pid, {:stream_complete, conversation_id, response})
  end

  defp notify_stream_complete(_liveview_pid, _conversation_id, _response), do: :ok

  defp notify_agent_status(liveview_pid, conversation_id, agent_name, status)
       when is_pid(liveview_pid) and is_binary(agent_name) do
    send(liveview_pid, {:agent_status, conversation_id, agent_name, status})
  end

  defp notify_agent_status(_liveview_pid, _conversation_id, _agent_name, _status), do: :ok

  defp check_and_start_profile_collection(state) do
    case MemoryManager.get_user_profile(state.user_id) do
      {:ok, profile} ->
        continue_profile_collection(state, profile)

      {:error, _} ->
        greeting = """
        안녕하세요! 👋 저는 당신의 AI 비서입니다.

        더 나은 서비스를 제공하기 위해 몇 가지 정보를 알고 싶어요.

        먼저, **어떻게 불러드리면 될까요?** 이름이나 별명을 알려주세요.
        """

        {:collecting, %{state | profile_state: :collecting_user_name, partial_profile: %{}},
         greeting}
    end
  end

  defp continue_profile_collection(state, profile) do
    user_name = Map.get(profile, "user_name") || Map.get(profile, :user_name)
    agent_name = Map.get(profile, "agent_name") || Map.get(profile, :agent_name)
    city = Map.get(profile, "city") || Map.get(profile, :city)

    cond do
      !user_name -> ask_user_name(state, profile)
      !agent_name -> ask_agent_name(state, profile, user_name)
      !city -> ask_city(state, profile, user_name, agent_name)
      true -> {:complete, %{state | profile_state: :complete}}
    end
  end

  defp ask_user_name(state, profile) do
    greeting = """
    안녕하세요! 👋 저는 당신의 AI 비서입니다.

    더 나은 서비스를 제공하기 위해 몇 가지 정보를 알고 싶어요.

    먼저, **어떻게 불러드리면 될까요?** 이름이나 별명을 알려주세요.
    """

    {:collecting, %{state | profile_state: :collecting_user_name, partial_profile: profile},
     greeting}
  end

  defp ask_agent_name(state, profile, user_name) do
    greeting = """
    #{user_name}님, 반가워요! 😊

    저에게도 이름을 지어주실 수 있나요? **저를 뭐라고 부르고 싶으세요?**
    (예: 아리, 제이, 클로버 등)
    """

    {:collecting, %{state | profile_state: :collecting_agent_name, partial_profile: profile},
     greeting}
  end

  defp ask_city(state, profile, user_name, agent_name) do
    greeting = """
    좋아요, #{user_name}님! 저는 이제 #{agent_name}(이)에요. 🎉

    마지막으로, **현재 어느 도시에 계신가요?**
    날씨나 시간 등 맞춤 정보를 제공하는 데 도움이 됩니다.
    """

    {:collecting, %{state | profile_state: :collecting_city, partial_profile: profile}, greeting}
  end

  defp process_profile_response(state, user_message),
    do: process_profile_response(state, user_message, nil)

  defp process_profile_response(state, user_message, liveview_pid) do
    save_user_message(state.conversation_id, user_message)

    trimmed_input = String.trim(user_message)

    case state.profile_state do
      :collecting_user_name ->
        new_profile = Map.put(state.partial_profile, :user_name, trimmed_input)
        save_partial_profile(state.user_id, new_profile)

        response = """
        #{trimmed_input}님, 반가워요! 😊

        저에게도 이름을 지어주실 수 있나요? **저를 뭐라고 부르고 싶으세요?**
        (예: 아리, 제이, 클로버 등)
        """

        save_message(state.conversation_id, %{
          role: :assistant,
          content: response,
          agent_id: state.agent_id
        })

        new_state = %{state | profile_state: :collecting_agent_name, partial_profile: new_profile}
        notify_stream_complete(liveview_pid, state.conversation_id, response)
        {:reply, {:ok, response}, new_state}

      :collecting_agent_name ->
        user_name =
          Map.get(state.partial_profile, :user_name) ||
            Map.get(state.partial_profile, "user_name")

        new_profile = Map.put(state.partial_profile, :agent_name, trimmed_input)
        save_partial_profile(state.user_id, new_profile)

        response = """
        좋아요, #{user_name}님! 저는 이제 #{trimmed_input}(이)에요. 🎉

        마지막으로, **현재 어느 도시에 계신가요?**
        날씨나 시간 등 맞춤 정보를 제공하는 데 도움이 됩니다.
        """

        save_message(state.conversation_id, %{
          role: :assistant,
          content: response,
          agent_id: state.agent_id
        })

        new_state = %{state | profile_state: :collecting_city, partial_profile: new_profile}
        notify_stream_complete(liveview_pid, state.conversation_id, response)
        {:reply, {:ok, response}, new_state}

      :collecting_city ->
        user_name =
          Map.get(state.partial_profile, :user_name) ||
            Map.get(state.partial_profile, "user_name")

        agent_name =
          Map.get(state.partial_profile, :agent_name) ||
            Map.get(state.partial_profile, "agent_name")

        new_profile = Map.put(state.partial_profile, :city, trimmed_input)

        case MemoryManager.save_user_profile(state.user_id, new_profile) do
          {:ok, _} ->
            Logger.info("Profile collection completed for user: #{user_name}")

          {:error, reason} ->
            Logger.warning("Failed to save profile: #{inspect(reason)}")
        end

        response = """
        완벽해요! 🎊

        **#{user_name}**님, #{trimmed_input}에서 만나뵙게 되어 기쁩니다!
        저 **#{agent_name}**(이)가 앞으로 최선을 다해 도와드릴게요.

        무엇이든 물어보세요! 계산, 웹 검색, 날씨 등 다양한 도움을 드릴 수 있어요. 😄
        """

        save_message(state.conversation_id, %{
          role: :assistant,
          content: response,
          agent_id: state.agent_id
        })

        new_state = %{state | profile_state: :complete, partial_profile: new_profile}
        notify_stream_complete(liveview_pid, state.conversation_id, response)
        {:reply, {:ok, response}, new_state}
    end
  end

  defp save_partial_profile(user_id, profile) do
    MemoryManager.save_user_profile(user_id, profile)
  end

  defp process_streaming_message(state, user_message, liveview_pid) do
    process_group_chat(state, user_message, liveview_pid)
  end

  defp process_normal_message(state, user_message) do
    process_group_chat(state, user_message, nil)
  end

  defp process_group_chat(state, user_message, liveview_pid) do
    start_time = System.monotonic_time(:millisecond)
    notify_agent_status(liveview_pid, state.conversation_id, state.agent.name, :running)
    worker_agents = refresh_worker_agents(state.worker_agents)

    save_user_message(state.conversation_id, user_message)

    case GroupChat.run(%{
           supervisor: state.agent,
           workers: worker_agents,
           conversation_id: state.conversation_id,
           user_id: state.user_id,
           user_request: user_message,
           liveview_pid: liveview_pid
         }) do
      {:ok, result} ->
        duration_ms = System.monotonic_time(:millisecond) - start_time

        worker_label = "group_chat"
        record_performance_metric(state, worker_label, duration_ms, true)

        notify_agent_status(liveview_pid, state.conversation_id, state.agent.name, :idle)

        if is_pid(liveview_pid) do
          send(liveview_pid, {:stream_complete, state.conversation_id, result})
        end

        {:reply, {:ok, result}, %{state | worker_agents: worker_agents}}

      {:error, reason} = error ->
        duration_ms = System.monotonic_time(:millisecond) - start_time

        error_message = "작업 수행 중 오류가 발생했습니다: #{inspect(reason)}"

        save_message(state.conversation_id, %{
          role: :assistant,
          content: error_message,
          agent_id: state.agent_id,
          visibility: :final
        })

        record_performance_metric(state, "group_chat", duration_ms, false)
        record_error_pattern(state, user_message, reason)

        notify_agent_status(liveview_pid, state.conversation_id, state.agent.name, :error)

        if is_pid(liveview_pid) do
          send(liveview_pid, {:stream_complete, state.conversation_id, error_message})
        end

        {:reply, error, %{state | worker_agents: worker_agents}}
    end
  end

  @impl true
  def terminate(reason, state) do
    Logger.info("SupervisorAgent terminating: #{inspect(reason)}")

    save_conversation_summary(state)

    Enum.each(state.worker_agents, fn {_agent, pid} ->
      if Process.alive?(pid) do
        Process.exit(pid, :shutdown)
      end
    end)

    :ok
  end

  defp via_tuple(conversation_id) do
    {:via, Registry, {Core.Agent.Registry, {:supervisor, conversation_id}}}
  end

  defp start_workers(worker_agents_data) do
    Enum.map(worker_agents_data, fn agent ->
      case WorkerAgent.start_link(agent_id: agent.id) do
        {:ok, pid} ->
          {agent, pid}

        {:error, reason} ->
          Logger.error("Failed to start worker #{agent.name}: #{inspect(reason)}")
          {agent, nil}
      end
    end)
    |> Enum.filter(fn {_agent, pid} -> pid != nil end)
  end

  defp refresh_worker_agents(worker_agents) do
    Enum.map(worker_agents, fn {agent, pid} ->
      {Agents.get_agent(agent.id) || agent, pid}
    end)
  end

  defp init_profile_state(user_id) do
    case MemoryManager.get_user_profile(user_id) do
      {:ok, profile} ->
        user_name = Map.get(profile, "user_name") || Map.get(profile, :user_name)
        agent_name = Map.get(profile, "agent_name") || Map.get(profile, :agent_name)
        city = Map.get(profile, "city") || Map.get(profile, :city)

        if user_name && agent_name && city do
          {:complete, profile}
        else
          {:idle, profile}
        end

      {:error, _} ->
        {:idle, %{}}
    end
  end

  defp same_current_request?(history_content, current_request)
       when is_binary(history_content) and is_binary(current_request) do
    trimmed_history = String.trim(history_content)
    trimmed_current = String.trim(current_request)

    trimmed_history == trimmed_current ||
      (trimmed_history != "" && String.contains?(trimmed_current, trimmed_history))
  end

  defp same_current_request?(_history_content, _current_request), do: false

  defp save_message(conversation_id, attrs) do
    attrs_with_conv = Map.put(attrs, :conversation_id, conversation_id)

    %Message{}
    |> Message.changeset(attrs_with_conv)
    |> Repo.insert()
  end

  defp save_user_message(conversation_id, user_message) do
    duplicate? =
      conversation_id
      |> Conversations.list_recent_messages(2)
      |> Enum.any?(fn
        %{role: :user, content: content} -> same_current_request?(content, user_message)
        _message -> false
      end)

    if duplicate? do
      {:ok, :already_saved}
    else
      save_message(conversation_id, %{
        role: :user,
        content: user_message,
        agent_id: nil
      })
    end
  end

  defp record_performance_metric(state, worker_name, duration_ms, success) do
    key = "task_#{DateTime.utc_now() |> DateTime.to_unix()}"

    value = %{
      worker_used: worker_name,
      duration_ms: duration_ms,
      success: success,
      timestamp: DateTime.utc_now() |> DateTime.to_iso8601()
    }

    opts = [
      conversation_id: state.conversation_id,
      user_id: state.user_id,
      relevance_score: 0.5
    ]

    case MemoryManager.store(state.agent_id, :performance_metric, key, value, opts) do
      {:ok, _memory} ->
        Logger.debug("Recorded performance metric: #{worker_name} (#{duration_ms}ms, #{success})")

      {:error, reason} ->
        Logger.warning("Failed to record performance metric: #{inspect(reason)}")
    end
  end

  defp record_error_pattern(state, user_request, error_reason) do
    error_type = inspect(error_reason) |> String.slice(0, 50)
    key = "error_#{:erlang.phash2(error_type)}"

    value = %{
      user_request: user_request,
      error: inspect(error_reason),
      timestamp: DateTime.utc_now() |> DateTime.to_iso8601(),
      frequency: 1
    }

    existing =
      MemoryManager.retrieve(state.agent_id, :learned_pattern,
        key: key,
        user_id: state.user_id
      )

    value =
      case existing do
        [memory | _] ->
          old_value = memory.value
          %{value | frequency: Map.get(old_value, "frequency", 1) + 1}

        [] ->
          value
      end

    opts = [
      conversation_id: state.conversation_id,
      user_id: state.user_id,
      relevance_score: 0.7
    ]

    case MemoryManager.store(state.agent_id, :learned_pattern, key, value, opts) do
      {:ok, _memory} ->
        Logger.debug("Recorded error pattern: #{key}")

      {:error, reason} ->
        Logger.warning("Failed to record error pattern: #{inspect(reason)}")
    end
  end

  defp save_conversation_summary(state) do
    messages = get_conversation_messages(state.conversation_id)

    unless Enum.empty?(messages) do
      summary = generate_conversation_summary(messages)

      key = "conversation_#{state.conversation_id}"

      opts = [
        conversation_id: state.conversation_id,
        user_id: state.user_id,
        relevance_score: 0.8
      ]

      case MemoryManager.store(state.agent_id, :conversation_summary, key, summary, opts) do
        {:ok, _memory} ->
          Logger.debug("Saved conversation summary for #{state.conversation_id}")

        {:error, reason} ->
          Logger.warning("Failed to save conversation summary: #{inspect(reason)}")
      end
    end
  end

  defp get_conversation_messages(conversation_id) do
    import Ecto.Query

    from(m in Message,
      where: m.conversation_id == ^conversation_id,
      order_by: [asc: m.inserted_at]
    )
    |> Repo.all()
  end

  defp generate_conversation_summary(messages) do
    user_messages =
      messages
      |> Enum.filter(fn m -> m.role == :user end)
      |> Enum.map(fn m -> m.content end)

    assistant_messages =
      messages
      |> Enum.filter(fn m -> m.role == :assistant end)
      |> Enum.map(fn m -> m.content end)

    %{
      total_messages: length(messages),
      user_message_count: length(user_messages),
      assistant_message_count: length(assistant_messages),
      topics: extract_topics(user_messages),
      timestamp: DateTime.utc_now() |> DateTime.to_iso8601()
    }
  end

  defp extract_topics(user_messages) do
    user_messages
    |> Enum.take(5)
    |> Enum.map(fn msg -> String.slice(msg, 0, 50) end)
  end
end
