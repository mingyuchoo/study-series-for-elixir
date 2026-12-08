defmodule WebCrawlerTest do
  use ExUnit.Case

  test "normalize_url resolves absolute, root-relative, and relative URLs" do
    base = "https://example.com/docs/index.html"

    assert WebCrawler.normalize_url("https://other.test/a", base) == "https://other.test/a"
    assert WebCrawler.normalize_url("/about", base) == "https://example.com/about"
    assert WebCrawler.normalize_url("guide.html", base) == "https://example.com/docs/guide.html"
  end

  test "valid_url? accepts only http and https URLs with a host" do
    assert WebCrawler.valid_url?("https://example.com")
    assert WebCrawler.valid_url?("http://example.com/path")
    refute WebCrawler.valid_url?("mailto:test@example.com")
    refute WebCrawler.valid_url?("/relative/only")
  end

  test "extract_links parses and normalizes anchor hrefs" do
    html = """
    <html>
      <body>
        <a href="https://example.com/one">One</a>
        <a href="/two">Two</a>
        <a href="mailto:user@example.com">Mail</a>
      </body>
    </html>
    """

    links = WebCrawler.extract_links(html, "https://example.com")
    assert links == ["https://example.com/one", "https://example.com/two"]
  end

  test "save_results writes extracted URLs to a file" do
    path =
      Path.join(System.tmp_dir!(), "web_crawler_test_#{System.unique_integer([:positive])}.txt")

    on_exit(fn -> File.rm(path) end)

    urls = MapSet.new(["https://example.com"])
    assert :ok == WebCrawler.save_results(urls, path)
    assert File.read!(path) == "https://example.com"
  end
end
