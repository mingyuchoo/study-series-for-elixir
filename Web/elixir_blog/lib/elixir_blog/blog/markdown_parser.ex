defmodule ElixirBlog.Blog.MarkdownParser do
  @moduledoc """
  Provides functions for parsing Markdown content, generating table of contents,
  and calculating reading time for Korean blog posts.
  """

  alias ElixirBlog.Blog.MarkdownCache

  @doc """
  Converts Markdown text to HTML using MDEx.
  Uses ETS cache to avoid re-parsing the same content.
  Sanitizes HTML output to prevent XSS attacks.

  ## Examples

      iex> MarkdownParser.parse("# Hello\\n\\nThis is a test.")
      {:ok, "<h1>Hello</h1>\\n<p>This is a test.</p>\\n"}
  """
  def parse(markdown_text) when is_binary(markdown_text) do
    case MarkdownCache.get(markdown_text) do
      {:ok, cached_html} ->
        {:ok, cached_html}

      :miss ->
        content_without_frontmatter = remove_frontmatter(markdown_text)

        options = [
          extension: [
            strikethrough: true,
            table: true,
            autolink: true,
            tasklist: true,
            footnotes: true
          ],
          parse: [
            smart: true
          ],
          render: [
            unsafe: false,
            hardbreaks: false
          ],
          syntax_highlight: nil
        ]

        case MDEx.to_html(content_without_frontmatter, options) do
          {:ok, html} ->
            sanitized_html = HtmlSanitizeEx.markdown_html(html)
            MarkdownCache.put(markdown_text, sanitized_html)
            {:ok, sanitized_html}

          {:error, error} ->
            {:error, error}
        end
    end
  end

  @doc """
  Generates a table of contents from Markdown text.
  Extracts H2 and H3 headings and returns a list of heading structs.

  Returns a list of maps with :level, :text, and :id keys.

  ## Examples

      iex> markdown = "## Introduction\\n\\n### Background\\n\\n## Conclusion"
      iex> MarkdownParser.generate_toc(markdown)
      [
        %{level: 2, text: "Introduction", id: "introduction"},
        %{level: 3, text: "Background", id: "background"},
        %{level: 2, text: "Conclusion", id: "conclusion"}
      ]
  """
  def generate_toc(markdown_text) when is_binary(markdown_text) do
    markdown_text
    |> String.split("\n")
    |> Enum.reduce([], fn line, acc ->
      cond do
        String.starts_with?(line, "### ") ->
          text = String.trim_leading(line, "### ")
          id = slugify(text)
          [%{level: 3, text: text, id: id} | acc]

        String.starts_with?(line, "## ") ->
          text = String.trim_leading(line, "## ")
          id = slugify(text)
          [%{level: 2, text: text, id: id} | acc]

        true ->
          acc
      end
    end)
    |> Enum.reverse()
  end

  @doc """
  Calculates estimated reading time in minutes for Korean text.
  Uses 250 words per minute as the baseline reading speed.

  Counts Korean syllables and words to determine reading time.

  ## Examples

      iex> MarkdownParser.calculate_reading_time("한글 텍스트입니다. " |> String.duplicate(100))
      1
  """
  def calculate_reading_time(markdown_text) when is_binary(markdown_text) do
    content = remove_frontmatter(markdown_text)

    clean_text =
      content
      |> String.replace(~r/```[\s\S]*?```/, "")
      |> String.replace(~r/`[^`]+`/, "")
      |> String.replace(~r/!\[.*?\]\(.*?\)/, "")
      |> String.replace(~r/\[([^\]]+)\]\([^\)]+\)/, "\\1")
      |> String.replace(~r/^\#{1,6}\s+/m, "")
      |> String.replace(~r/[*_~`]/, "")

    korean_chars = count_korean_characters(clean_text)
    english_words = count_english_words(clean_text)

    korean_minutes = korean_chars / 250
    english_minutes = english_words / 250

    total_minutes = korean_minutes + english_minutes

    max(ceil(total_minutes), 1)
  end

  defp remove_frontmatter(text) do
    case String.split(text, "---", parts: 3) do
      [_, _, content] -> content
      _ -> text
    end
  end

  defp count_korean_characters(text) do
    text
    |> String.graphemes()
    |> Enum.count(fn char ->
      case String.to_charlist(char) do
        [codepoint] when codepoint >= 0xAC00 and codepoint <= 0xD7A3 -> true
        _ -> false
      end
    end)
  end

  defp count_english_words(text) do
    text
    |> String.split(~r/\s+/)
    |> Enum.count(fn word ->
      String.match?(word, ~r/[a-zA-Z]+/)
    end)
  end

  defp slugify(text) do
    text
    |> String.downcase()
    |> String.replace(~r/[^\w\s가-힣-]/, "")
    |> String.replace(~r/\s+/, "-")
    |> String.trim("-")
  end
end
