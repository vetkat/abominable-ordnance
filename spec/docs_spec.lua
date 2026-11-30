-- Checks that the docs still describe the code. A rule list in the docs
-- that differs from the test is wrong, and nobody notices until a reader
-- trusts it.

local A = require("spec.support.architecture")

local function read(path)
  local f = assert(io.open(path, "r"), "cannot open " .. path)
  local s = f:read("*a")
  f:close()
  return s
end

-- The names in backticks in the first paragraph that states the core
-- rule ("never names"). A paragraph ends at a blank line.
local function rule_names(text)
  for paragraph in (text .. "\n\n"):gmatch("(.-)\n%s*\n") do
    if paragraph:find("never names", 1, true) then
      local names = {}
      for name in paragraph:gmatch("`([%w_]+)`") do
        names[#names + 1] = name
      end
      return names
    end
  end
  return {}
end

describe("docs/architecture.md", function()
  local text = read("docs/architecture.md")

  it("names the same game API as the architecture test", function()
    local names = rule_names(text)
    table.sort(names)
    local expected = {}
    for _, name in ipairs(A.GAME_API) do
      expected[#expected + 1] = name
    end
    table.sort(expected)
    assert.are.same(expected, names)
  end)

  it("still forbids math.random", function()
    assert.truthy(text:find("math.random", 1, true))
  end)
end)

describe("the rule finder", function()
  it("reads the names from the rule paragraph, across a line break", function()
    local text = "x\n\nA module never names `a`\nor `b`.\n\nLater `c`.\n"
    assert.are.same({ "a", "b" }, rule_names(text))
  end)

  it("gives an empty list without a rule line", function()
    assert.are.same({}, rule_names("nothing here"))
  end)
end)

-- The section from a "## " heading to the next "## " heading or the end.
local function section(text, heading)
  local start = text:find("\n## " .. heading .. "\n", 1, true)
  if not start then
    return nil
  end
  local rest = text:sub(start + 1)
  local stop = rest:find("\n## ", 4, true)
  return stop and rest:sub(1, stop) or rest
end

describe("mod-description-long.md, the mod portal page", function()
  local page = read("mod-description-long.md")
  local readme = read("README.md")

  it("has the README's statement on generative AI, word for word", function()
    local statement = section(readme, "Use of generative AI")
    assert.truthy(statement, "README.md has no AI statement")
    assert.are.equal(statement, section(page, "Use of generative AI"))
  end)

  it("has the README's credits, word for word, before the AI statement", function()
    local credits = section(readme, "Credits")
    assert.truthy(credits, "README.md has no credits")
    assert.are.equal(credits, section(page, "Credits"))
    for name, text in pairs({ ["README.md"] = readme, ["the portal page"] = page }) do
      local _, stop = text:find(credits, 1, true)
      assert.are.equal("## Use of generative AI\n", text:sub(stop + 1, stop + 24), name)
    end
  end)

  it("warns about saves as the README does", function()
    local warning = readme:match("\n(> %*%*Warning:%*%*.-)\n\n")
    assert.truthy(warning, "README.md has no save warning")
    assert.truthy(page:find(warning, 1, true), "the portal page lacks the save warning")
  end)

  it("links only to full URLs, since the portal has no repository files", function()
    local targets = {}
    for target in page:gmatch("%]%(([^)%s]+)") do
      targets[#targets + 1] = target
    end
    -- Reference definitions, such as [ref]: path.
    for target in ("\n" .. page):gmatch("\n%s*%[[^%]]+%]:%s*(%S+)") do
      targets[#targets + 1] = target
    end
    assert.is_true(#targets > 0, "the page has no links to check")
    for _, target in ipairs(targets) do
      assert.truthy(target:match("^https://"), "relative link: " .. target)
    end
  end)
end)

describe("the section finder", function()
  it("stops at the next heading", function()
    assert.are.equal("## A\nx\n", section("t\n## A\nx\n## B\ny\n", "A"))
  end)

  it("runs to the end for the last heading", function()
    assert.are.equal("## B\ny\n", section("t\n## A\nx\n## B\ny\n", "B"))
  end)

  it("gives nil for a missing heading", function()
    assert.is_nil(section("t\n## A\n", "C"))
  end)
end)
