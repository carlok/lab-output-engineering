-- Render ```mermaid blocks to PDF figures with mermaid-cli (mmdc), light theme.
local outdir = "build/figures"
os.execute("mkdir -p " .. outdir)

function CodeBlock(el)
  if not el.classes:includes("mermaid") then return nil end
  local name = pandoc.sha1(el.text)
  local src = outdir .. "/" .. name .. ".mmd"
  local out = outdir .. "/" .. name .. ".pdf"
  local f = io.open(out, "r")
  if f then f:close() else
    local s = io.open(src, "w"); s:write(el.text); s:close()
    local cfg = os.getenv("PUPPETEER_CFG")
    local p = cfg and (" -p " .. cfg) or ""
    assert(os.execute("mmdc -t default -b white -f -i " .. src .. " -o " .. out .. p))
  end
  return pandoc.Para({ pandoc.Image({}, out) })
end
