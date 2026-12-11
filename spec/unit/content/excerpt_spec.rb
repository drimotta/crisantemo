# frozen_string_literal: true

# Drives docs/user-stories/v0.1.0/05-reading.md (INDEX): each entry shows the
# abstract, or else the first prose paragraph of the body as plain text.
RSpec.describe Crisantemo::Content::Excerpt do
  subject(:excerpt) { described_class.new }

  it "uses the abstract when there is one" do
    expect(excerpt.call(abstract: "  The short version. ", body: "Long body."))
      .to eq("The short version.")
  end

  it "falls back to the first paragraph when the abstract is blank" do
    expect(excerpt.call(abstract: "  ", body: "First.\n\nSecond.")).to eq("First.")
    expect(excerpt.call(abstract: nil, body: "First.")).to eq("First.")
  end

  it "skips headings, code blocks, quotes and lone images to find prose" do
    body = <<~MD
      # Title

      ![photo](https://img.example/a.jpg)

      ```ruby
      puts 1
      ```

      > A quote.

      The real start.
    MD

    expect(excerpt.call(abstract: nil, body:)).to eq("The real start.")
  end

  it "returns plain text without Markdown formatting" do
    body = "Some *emphasis*, a [link](https://x.example), `code`\nand a note.[^1]\n\n[^1]: n"

    expect(excerpt.call(abstract: nil, body:))
      .to eq("Some emphasis, a link, code and a note.")
  end

  it "ignores raw HTML" do
    expect(excerpt.call(abstract: nil, body: "Hi <b>there</b>.")).to eq("Hi there.")
  end

  it "returns an empty string when there is no prose" do
    expect(excerpt.call(abstract: nil, body: "# Only a heading")).to eq("")
  end
end
