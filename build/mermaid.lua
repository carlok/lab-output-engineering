-- Render ```mermaid blocks to PDF figures with mermaid-cli (mmdc), light theme from build/mermaid.json.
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
    assert(os.execute("mmdc -c build/mermaid.json -b white --pdfFit -i " .. src .. " -o " .. out .. p))
    os.remove(src)
  end
  -- same scale for every diagram, so the box text matches across figures
  return pandoc.RawBlock("latex", "\\begin{center}\\includegraphics[scale=0.76]{" .. out .. "}\\end{center}")
end
