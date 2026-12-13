-- cv.lua: the {{< cv SECTION >}} shortcode.
--
-- Reads data/SECTION.yml from the project root and renders it for the CV, as HTML
-- <div>s (styled in theme.scss) or as calls to cv-entry() from the Typst template.
--
-- The document's `cv-form` metadata picks the form:
--   long  (default) every entry, in the CV's original wording;
--   short           a compact selection (entries marked `short: true`, compact lines).
-- Neither form rewords anything: the short form only leaves things out.
--
-- Usage:
--   {{< cv education >}}  {{< cv experience >}}  {{< cv visits >}}  {{< cv positions >}}
--   {{< cv software >}}   {{< cv students >}}    {{< cv publications >}}
--   {{< cv talks types="Talk,Poster" >}}   (filter on the `type` field)
--   {{< cv proposals role=pi >}}           (pi | coi)

local stringify = pandoc.utils.stringify

local MONTHS = { "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" }

local function is_typst()
  return quarto.doc.is_format("typst")
end

-- Read a YAML file and return its contents as Pandoc metadata, with every string
-- parsed as Markdown. Wrapping the file under a key lets the top level be a list.
local function read_data(name)
  local root = quarto.project.directory or "."
  local path = pandoc.path.join({ root, "data", name .. ".yml" })
  local f = io.open(path, "r")
  if not f then
    error("cv shortcode: cannot open " .. path)
  end
  local text = f:read("a")
  f:close()
  local lines = {}
  for line in (text .. "\n"):gmatch("(.-)\n") do
    lines[#lines + 1] = "  " .. line
  end
  local doc = pandoc.read("---\ndata:\n" .. table.concat(lines, "\n") .. "\n---\n", "markdown")
  return doc.meta.data
end

local function str(value)
  if value == nil then
    return nil
  end
  local s = stringify(value)
  return s ~= "" and s or nil
end

local function truthy(value)
  local s = str(value)
  return s == "true" or s == "yes"
end

-- Coerce a metadata value to Inlines.
local function inlines(value)
  if value == nil then
    return pandoc.Inlines({})
  end
  local t = pandoc.utils.type(value)
  if t == "Inlines" then
    return value
  elseif t == "Blocks" then
    return pandoc.utils.blocks_to_inlines(value)
  end
  return pandoc.Inlines({ pandoc.Str(stringify(value)) })
end

-- Coerce a metadata value to Blocks (a single paragraph for inline values).
local function blocks(value)
  if pandoc.utils.type(value) == "Blocks" then
    return value
  end
  return pandoc.Blocks({ pandoc.Para(inlines(value)) })
end

-- "2025-10-13" -> "Oct 2025"; other strings are returned unchanged.
local function month_year(value)
  local s = str(value)
  if not s then
    return nil
  end
  local y, m = s:match("^(%d%d%d%d)%-(%d%d)")
  if y then
    return MONTHS[tonumber(m)] .. " " .. y
  end
  return s
end

local function linked(content, url)
  local u = str(url)
  if u then
    return pandoc.Inlines({ pandoc.Link(content, u) })
  end
  return pandoc.Inlines(content)
end

-- Concatenate strings and Inlines into one Inlines.
local function concat(...)
  local out = pandoc.Inlines({})
  for _, part in ipairs({ ... }) do
    if type(part) == "string" then
      out:extend(pandoc.Inlines(part))
    elseif part then
      out:extend(part)
    end
  end
  return out
end

local function to_typst(content)
  return (pandoc.write(pandoc.Pandoc(content), "typst"):gsub("%s+$", ""))
end

-- One entry: a heading line, an optional body, and an optional date on the right.
local function entry(head, body, date)
  local content = pandoc.Blocks({ body and pandoc.Para(head) or pandoc.Plain(head) })
  if body then
    content:extend(body)
  end
  local date_inlines = date and pandoc.Inlines(date) or nil
  if is_typst() then
    local d = date_inlines and to_typst({ pandoc.Plain(date_inlines) }) or ""
    return pandoc.RawBlock("typst", "#cv-entry(date: [" .. d .. "])[\n" .. to_typst(content) .. "\n]")
  end
  local parts = pandoc.Blocks({ pandoc.Div(content, pandoc.Attr("", { "cv-body" })) })
  if date_inlines then
    parts:insert(pandoc.Div(pandoc.Plain(date_inlines), pandoc.Attr("", { "cv-date" })))
  end
  return pandoc.Div(parts, pandoc.Attr("", { "cv-entry" }))
end

local function bullets(list)
  local items = {}
  for _, inl in ipairs(list) do
    items[#items + 1] = { pandoc.Plain(inl) }
  end
  return pandoc.BulletList(items)
end

local function list_of(data)
  local out = {}
  for _, item in ipairs(data or {}) do
    out[#out + 1] = item
  end
  return out
end

-- Sections ---------------------------------------------------------------------
-- Each renderer gets (data, kwargs, short) and returns Blocks.

local render = {}

function render.education(data)
  local out = pandoc.Blocks({})
  for _, e in ipairs(list_of(data)) do
    out:insert(entry(inlines(e.text)))
  end
  return out
end

function render.experience(data, _, short)
  local out = pandoc.Blocks({})
  for _, e in ipairs(list_of(data)) do
    local head = concat({ pandoc.Strong(inlines(e.title)) }, { pandoc.LineBreak() }, inlines(e.org))
    local body = nil
    if e.details and (not short or truthy(e.short)) then
      body = blocks(e.details)
    end
    out:insert(entry(head, body, str(e.date)))
  end
  return out
end

function render.visits(data)
  local items = {}
  for _, e in ipairs(list_of(data)) do
    items[#items + 1] = inlines(e.text)
  end
  return pandoc.Blocks({ bullets(items) })
end

function render.positions(data, _, short)
  local items = {}
  for _, e in ipairs(list_of(data)) do
    if not short or truthy(e.short) then
      items[#items + 1] = inlines(e.text)
    end
  end
  return pandoc.Blocks({ bullets(items) })
end

function render.software(data, _, short)
  local full, names = {}, {}
  for _, e in ipairs(list_of(data)) do
    if e.cv and not truthy(e["cv-skip"]) then
      if not short or truthy(e.short) then
        full[#full + 1] = inlines(e.cv)
      else
        names[#names + 1] = linked({ pandoc.Strong(inlines(e.title)) }, e.path)
      end
    end
  end
  if #names > 0 then
    local line = pandoc.Inlines({})
    for i, n in ipairs(names) do
      if i > 1 then
        line:extend(pandoc.Inlines(", "))
      end
      line:extend(n)
    end
    full[#full + 1] = line
  end
  return pandoc.Blocks({ bullets(full) })
end

function render.talks(data, kwargs, short)
  local wanted = nil
  local types = str(kwargs.types)
  if types then
    wanted = {}
    for t in types:gmatch("[^,]+") do
      wanted[t:match("^%s*(.-)%s*$")] = true
    end
  end
  local talks = list_of(data)
  table.sort(talks, function(a, b)
    return str(a.date) > str(b.date)
  end)
  local out, items = pandoc.Blocks({}), {}
  for _, e in ipairs(talks) do
    if not wanted or wanted[str(e.type)] then
      if short then
        local head = concat({ pandoc.Strong(inlines(e.title)) }, " · ", linked(inlines(e.event), e.path))
        out:insert(entry(head, nil, month_year(e.date)))
      else
        items[#items + 1] = inlines(e.cv)
      end
    end
  end
  if not short then
    out:insert(bullets(items))
  end
  return out
end

-- A citation in the style of the original CV:
--   “Title”, Venue, vol. V, no. N, p. P, Authors (Year). Note.
function render.publications(data)
  local items = {}
  for _, p in ipairs(list_of(data)) do
    local kind = str(p.kind)
    local year = (str(p.date) or ""):sub(1, 4)
    local title = concat("“", linked({ pandoc.Strong({ pandoc.Emph(inlines(p.title)) }) }, p.path), "”")
    local authors = inlines(p["authors-cv"] or p.authors)
    local line
    if kind == "preprint" then
      line = concat(title, ", ", { pandoc.Emph({ pandoc.Str("arXiv:" .. (str(p.eprint) or "")) }) },
        ". Preprint, ", { pandoc.Emph({ pandoc.Str("arXiv") }) }, ", ", authors, " (" .. year .. ").")
    elseif kind == "proceedings" then
      line = concat(title, ", ", authors, ", in the ", { pandoc.Emph(inlines(p["container-title"])) },
        " (" .. year .. ").")
    else
      line = concat(title, ", ", { pandoc.Emph(inlines(p["container-title"])) })
      if p.volume then
        line = concat(line, ", vol. " .. str(p.volume))
      end
      if p.issue then
        line = concat(line, ", no. " .. str(p.issue))
      end
      if p.page then
        line = concat(line, ", p. " .. str(p.page))
      end
      line = concat(line, ", ", authors, " (" .. year .. ").")
    end
    if p.note then
      line = concat(line, " ", inlines(p.note), ".")
    end
    items[#items + 1] = { pandoc.Plain(line) }
  end
  return pandoc.Blocks({ pandoc.OrderedList(items, pandoc.ListAttributes(1, "Decimal", "Period")) })
end

function render.proposals(data, kwargs, short)
  local role = str(kwargs.role) or "pi"
  if role == "pi" then
    local out, items = pandoc.Blocks({}), {}
    for _, p in ipairs(list_of(data.pi)) do
      local quoted = concat("“", inlines(p.title), "”")
      if short then
        local hours = str(p.hours)
        out:insert(entry(concat({ pandoc.Strong(inlines(p.id)) }, " ", quoted), nil, hours and (hours .. " h") or nil))
      else
        local line = concat({ pandoc.Strong(concat(inlines(p.id), ":")) }, " ", quoted)
        if p.granted then
          line = concat(line, ". ", { pandoc.Strong(inlines(p.granted)) })
        end
        items[#items + 1] = line
      end
    end
    if not short then
      out:insert(bullets(items))
    end
    return out
  end
  local items = {}
  for _, p in ipairs(list_of(data.coi)) do
    items[#items + 1] = concat({ pandoc.Strong(concat(inlines(p.id), ":")) }, " “", inlines(p.title), "” (",
      { pandoc.Strong({ pandoc.Str("PI") }) }, ": ", inlines(p.pi), ").")
  end
  return pandoc.Blocks({ bullets(items) })
end

function render.students(data)
  local periods = {}
  for _, period in ipairs(list_of(data.periods)) do
    local names = {}
    for _, s in ipairs(list_of(period.students)) do
      names[#names + 1] = inlines(s)
    end
    periods[#periods + 1] = {
      pandoc.Plain(concat("From ", { pandoc.Strong(inlines(period.period)) }, ":")),
      bullets(names),
    }
  end
  return pandoc.Blocks({ pandoc.Para(inlines(data.intro)), pandoc.BulletList(periods) })
end

return {
  cv = function(args, kwargs, meta)
    local name = args[1] and str(args[1])
    if not name or not render[name] then
      error("cv shortcode: unknown section '" .. tostring(name) .. "'")
    end
    local short = str(meta["cv-form"]) == "short"
    local kw = {}
    for k, v in pairs(kwargs) do
      kw[k] = v
    end
    local out = render[name](read_data(name), kw, short)
    if is_typst() then
      return out
    end
    return pandoc.Blocks({ pandoc.Div(out, pandoc.Attr("", { "cv-section" })) })
  end,
}
