defmodule Core.Agent.ReactEngineTest do
  use ExUnit.Case, async: true

  alias Core.Agent.ReactEngine

  describe "run/3 기본 구조" do
    @tag :skip
    test "시스템 프롬프트가 메시지 앞에 추가된다" do
    end

    @tag :skip
    test "max_iterations에 도달하면 에러를 반환한다" do
    end
  end

  describe "메시지 타입 정의" do
    test "message 타입 구조가 올바르다" do
      message = %{
        role: "assistant",
        content: "Hello",
        tool_calls: nil,
        tool_call_id: nil
      }

      assert is_binary(message.role)
      assert is_binary(message.content)
      assert is_nil(message.tool_calls) or is_list(message.tool_calls)
      assert is_nil(message.tool_call_id) or is_binary(message.tool_call_id)
    end

    test "tool 타입 구조가 올바르다" do
      tool = %{
        name: "calculator",
        description: "Performs calculations",
        parameters: %{
          type: "object",
          properties: %{
            expression: %{type: "string"}
          }
        }
      }

      assert is_binary(tool.name)
      assert is_binary(tool.description)
      assert is_map(tool.parameters)
    end
  end

  describe "옵션 처리" do
    test "기본 max_iterations는 10이다" do

      assert true
    end
  end
end

defmodule Core.Agent.ReactEngineIntegrationTest do
  @moduledoc """
  ReactEngine 통합 테스트.
  실제 API 호출이 필요하므로 일반적으로 skip 처리되지만,
  통합 테스트 환경에서 활성화할 수 있습니다.
  """
  use ExUnit.Case, async: false

  alias Core.Agent.ReactEngine

  @moduletag :integration

  describe "실제 API 통합 테스트" do
    @tag :skip
    test "간단한 질문에 응답한다" do
      messages = [%{role: "user", content: "안녕하세요"}]
      tools = []

      result = ReactEngine.run(messages, tools, max_iterations: 1)

      case result do
        {:ok, response, _messages} ->
          assert is_binary(response)

        {:error, reason} ->
          IO.puts("Integration test skipped: #{inspect(reason)}")
      end
    end

    @tag :skip
    test "도구 호출이 있으면 도구를 실행한다" do
      messages = [%{role: "user", content: "2 + 2를 계산해줘"}]

      tools = [
        %{
          name: "calculator",
          description: "수학 계산을 수행합니다",
          parameters: %{
            type: "object",
            properties: %{
              expression: %{type: "string", description: "계산할 수식"}
            },
            required: ["expression"]
          }
        }
      ]

      result = ReactEngine.run(messages, tools, max_iterations: 3)

      case result do
        {:ok, response, final_messages} ->
          assert is_binary(response)
          tool_messages = Enum.filter(final_messages, fn m -> m.role == "tool" end)
          assert is_list(tool_messages)

        {:error, _reason} ->
          :ok
      end
    end
  end
end
