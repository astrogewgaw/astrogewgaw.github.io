-- cv.lua: the {{< cv SECTION >}} shortcode.
--
-- Reads data/SECTION.yml from the project root and renders it as CV entries:
-- HTML <div>s (styled in theme.scss) or calls to cv-entry() from the Typst template.
--
-- Usage:
--   {{< cv education >}}  {{< cv experience >}}  {{< cv visits >}}
--   {{< cv positions >}}  {{< cv software >}}     {{< cv students >}}
--   {{< cv publications kind=refereed >}}   (refereed | preprint | proceedings | atel)
--   {{< cv talks types="Talk,Poster" >}}     (filter on the `type` field)
--   {{< cv proposals role=pi >}}             (pi | coi)

local stringify = pandoc.utils.stringify

local MONTHS = { "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" }
local PUBLICATION_ORDER = { "refereed", "preprint", "proceedings", "atel" }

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

-- Coerce a metadata value to Inlines.
local function inlines(value)
  if value == nil then
    return nil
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
  if value == nil then
    return nil
  end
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

local function concat(...)
  local out = pandoc.Inlines({})
  for _, part in ipairs({ ... }) do
    if type(part) == "string" then
      out:insert(pandoc.Str(part))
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
  local date_inlines = date and pandoc.Inlines({ pandoc.Str(date) }) or nil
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

local function section(items)
  if is_typst() then
    return items
  end
  return pandoc.Blocks({ pandoc.Div(items, pandoc.Attr("", { "cv-section" })) })
end

local function list_of(data)
  local out = {}
  for _, item in ipairs(data or {}) do
    out[#out + 1] = item
  end
  return out
end

-- Sections ---------------------------------------------------------------------

local render = {}

function render.education(data)
  local out = pandoc.Blocks({})
  for _, e in ipairs(list_of(data)) do
    local head = concat({ pandoc.Strong(inlines(e.degree)) }, ", ", inlines(e.institution))
    out:insert(entry(head, e.details and blocks(e.details), str(e.date)))
  end
  return out
end

function render.experience(data)
  local out = pandoc.Blocks({})
  for _, e in ipairs(list_of(data)) do
    local head = concat({ pandoc.Strong(inlines(e.title)) }, { pandoc.LineBreak() }, { pandoc.Emph(inlines(e.org)) })
    out:insert(entry(head, e.details and blocks(e.details), str(e.date)))
  end
  return out
end

function render.visits(data)
  local out = pandoc.Blocks({})
  for _, e in ipairs(list_of(data)) do
    local head = linked({ pandoc.Strong(inlines(e.title)) }, e.url)
    out:insert(entry(head, e.details and blocks(e.details), str(e.date)))
  end
  return out
end

function render.positions(data)
  local out = pandoc.Blocks({})
  for _, e in ipairs(list_of(data)) do
    out:insert(entry(inlines(e.title), nil, str(e.date)))
  end
  return out
end

function render.software(data)
  local items = {}
  for _, e in ipairs(list_of(data)) do
    local name = linked({ pandoc.Strong({ pandoc.Code(str(e.title)) }) }, e.path)
    items[#items + 1] = { pandoc.Plain(concat(name, ": ", inlines(e.description))) }
  end
  return pandoc.Blocks({ pandoc.BulletList(items) })
end

function render.talks(data, kwargs)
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
  local out = pandoc.Blocks({})
  for _, e in ipairs(talks) do
    if not wanted or wanted[str(e.type)] then
      local head = concat({ pandoc.Strong(inlines(e.title)) }, " · ", linked(inlines(e.event), e.path))
      out:insert(entry(head, nil, month_year(e.date)))
    end
  end
  return out
end

function render.publications(data, kwargs)
  local kind = str(kwargs.kind)
  -- Number publications continuously across the groups, in PUBLICATION_ORDER.
  local counts = {}
  for _, p in ipairs(list_of(data)) do
    local k = str(p.kind)
    counts[k] = (counts[k] or 0) + 1
  end
  local start = 1
  for _, k in ipairs(PUBLICATION_ORDER) do
    if k == kind then
      break
    end
    start = start + (counts[k] or 0)
  end
  local items = {}
  for _, p in ipairs(list_of(data)) do
    if not kind or str(p.kind) == kind then
      local year = (str(p.date) or ""):sub(1, 4)
      local title = concat("“", linked(inlines(p.title), p.path), "”")
      local venue = concat({ pandoc.Emph(inlines(p["container-title"])) })
      if p.volume then
        venue = concat(venue, " ", inlines(p.volume))
      end
      local line = concat(inlines(p["authors-cv"] or p.authors), " (", year, "). ", title, ". ", venue, ".")
      items[#items + 1] = { pandoc.Plain(line) }
    end
  end
  if #items == 0 then
    return pandoc.Blocks({})
  end
  return pandoc.Blocks({ pandoc.OrderedList(items, pandoc.ListAttributes(start, "Decimal", "Period")) })
end

function render.proposals(data, kwargs)
  local role = str(kwargs.role) or "pi"
  local out = pandoc.Blocks({})
  if role == "pi" then
    local total, granted = 0, 0
    for _, p in ipairs(list_of(data.pi)) do
      local hours = tonumber(str(p.hours) or "")
      total = total + 1
      if hours then
        granted = granted + hours
      end
      local head = concat({ pandoc.Strong(inlines(p.id)) }, " ", inlines(p.title))
      out:insert(entry(head, nil, hours and (string.format("%d h", hours)) or nil))
    end
    out:insert(1, pandoc.Para({
      pandoc.Str(string.format("%d proposals as PI, with %d hours of GMRT time granted.", total, granted)),
    }))
    return out
  end
  -- Co-I: collapse proposals with the same title and PI into one line.
  local groups, order = {}, {}
  for _, p in ipairs(list_of(data.coi)) do
    local key = str(p.title) .. "|" .. str(p.pi)
    if not groups[key] then
      groups[key] = { title = p.title, pi = p.pi, ids = {} }
      order[#order + 1] = key
    end
    table.insert(groups[key].ids, str(p.id))
  end
  local items = {}
  for _, key in ipairs(order) do
    local g = groups[key]
    local ids = table.concat(g.ids, ", ")
    items[#items + 1] = {
      pandoc.Plain(concat({ pandoc.Strong({ pandoc.Str(ids) }) }, " ", inlines(g.title), " (PI: ", inlines(g.pi), ")")),
    }
  end
  return pandoc.Blocks({ pandoc.BulletList(items) })
end

function render.students(data)
  local out = pandoc.Blocks({})
  for _, period in ipairs(list_of(data)) do
    local parts = pandoc.Inlines({})
    for i, s in ipairs(list_of(period.students)) do
      if i > 1 then
        parts:insert(pandoc.Str("; "))
      end
      parts:extend(concat({ pandoc.Strong(inlines(s.name)) }, " (", inlines(s.institution), ", ", inlines(s.role), ")"))
    end
    out:insert(entry(parts, nil, str(period.period)))
  end
  return out
end

return {
  cv = function(args, kwargs)
    local name = args[1] and str(args[1])
    if not name or not render[name] then
      error("cv shortcode: unknown section '" .. tostring(name) .. "'")
    end
    local kw = {}
    for k, v in pairs(kwargs) do
      kw[k] = v
    end
    return section(render[name](read_data(name), kw))
  end,
}
