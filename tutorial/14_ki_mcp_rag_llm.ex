-- =============================================================================
-- Euphorix Tutorial - Kapitel 14: KI-Agenten, MCP, Hybrid-RAG & LLM-Client
-- Behandelte Module: std/mcp.e, std/rag.e, std/llm.e
-- Ausführen mit: ./euphorix tutorial/14_ki_mcp_rag_llm.ex
-- =============================================================================

include std/mcp.e as mcp
include std/rag.e as rag
include std/llm.e as llm

puts(1, "=====================================================================\n")
puts(1, "  KAPITEL 14: KI-Agenten (MCP Server, Hybrid-RAG & LLM-Client)\n")
puts(1, "=====================================================================\n\n")

-- -----------------------------------------------------------------------------
-- 1. std/llm.e - Universeller LLM-Client (Ollama, OpenAI, Anthropic, Mock)
-- Einheitliche Chat-, Completion- und Embedding-API (hier 100% offline via Mock).
-- -----------------------------------------------------------------------------
puts(1, "--- 1. std/llm.e ---\n")
sequence cli = llm:client(llm:PROVIDER_MOCK)
sequence emb = llm:embeddings(cli, "Euphorix High-Performance Java VM")
integer dim = 0
if length(emb) >= 2 and emb[1] = 1 then dim = length(emb[2]) end if
printf(1, "LLM-Client initialisiert (Offline-Mock) | Embedding-Dimensionen: %d\n\n", {dim})


-- -----------------------------------------------------------------------------
-- 2. std/rag.e - Hybride RAG-Engine (SQLite FTS5 BM25 + Vektor-Suche)
-- Indiziert Dokumente mit Chunking und beantwortet Fachfragen mit Quellenangaben.
-- -----------------------------------------------------------------------------
puts(1, "--- 2. std/rag.e ---\n")
sequence kb = rag:create_kb("tutorial_wissen", cli, ":memory:")

rag:add_document(kb, "doc-esp", "Euphorix Server Pages (ESP)",
    "Euphorix Server Pages (std/esp.e) rendert HTML, E-Mails, Nginx-Konfigurationen und " &
    "Markdown on-the-fly. Mit <%= expr %> erfolgt automatisches XSS-Escaping, mit <%- expr %> " &
    "die ungefilterte Rohausgabe für Nicht-HTML-Formate.")

rag:add_document(kb, "doc-finanz", "Euphorix Finanzsuite",
    "Die Finanzsuite unter eu_include/finanz/ enthält über 47 deutsche Finanz- und Steuerrechner " &
    "wie Einkommensteuer (§ 32a EStG), Brutto-Netto-Gehalt, Ratenkredit und Tilgungspläne.")

sequence treffer = rag:retrieve(kb, "XSS Escaping ESP Server Pages", 2, "hybrid")
printf(1, "Hybride RAG-Suche liefert %d relevante Chunks.\n", {length(treffer)})

sequence rag_antwort = rag:ask(kb, "Wie funktioniert XSS-Escaping in ESP?")
printf(1, "Quellen-Nachweis:\n%s\n", {rag:format_sources(rag_antwort)})
rag:close_kb(kb)


-- -----------------------------------------------------------------------------
-- 3. std/mcp.e - Model Context Protocol (MCP) Server & Tool-Registry
-- Stellt eigene Euphorix-Funktionen standardisiert für KI-Agenten bereit.
-- -----------------------------------------------------------------------------
puts(1, "--- 3. std/mcp.e ---\n")

function tool_mwst(sequence args)
    atom netto = mcp:arg_num(args, "netto", 0.0)
    atom satz  = mcp:arg_num(args, "satz", 19.0)
    atom brutto = netto * (1.0 + satz / 100.0)
    return mcp:tool_result(sprintf("Netto %.2f EUR + %.1f%% MwSt = %.2f EUR Brutto", {netto, satz, brutto}))
end function

integer srv = mcp:server("euphorix-tutorial-mcp", "1.0.0", "Tutorial MCP-Server")
mcp:register_tool(srv, "berechne_mwst", "Berechnet den Bruttobetrag aus Netto und MwSt-Satz", {
    {"netto", "number", "Nettobetrag in EUR", 1},
    {"satz",  "number", "MwSt-Satz in Prozent", 0}
}, routine_id("tool_mwst"))

sequence init_resp = mcp:dispatch(srv,
    `{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"tutorial","version":"1.0"}}}`)
sequence call_resp = mcp:dispatch(srv,
    `{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"berechne_mwst","arguments":{"netto":100.0,"satz":19.0}}}`)

printf(1, "MCP initialize Antwort: %d Bytes JSON-RPC\n", {length(init_resp)})
printf(1, "MCP tools/call Antwort: %s\n\n", {call_resp})


-- -----------------------------------------------------------------------------
-- 4. Produktionsfertiger PostgreSQL Text-to-SQL MCP-Server (tools/pg_mcp_server.ex)
-- Inspiziert Live-Tabellen, FKs, Indizes, erkennt synonym_regeln/pg_trgm/pgvector
-- automatisch und erzwingt strikte READ-ONLY-Transaktionen für KI-Clients!
-- -----------------------------------------------------------------------------
puts(1, "--- 4. PostgreSQL Text-to-SQL MCP-Server (tools/pg_mcp_server.ex) ---\n")
puts(1, "  Selbsttest ohne externe DB:  ./euphorix tools/pg_mcp_server.ex --selftest\n")
puts(1, "  Demo mit Embedded PG 19:     ./euphorix examples/19_pg_mcp_client_demo.ex\n")
puts(1, "  Eigene PostgreSQL-DB:        ./euphorix tools/pg_mcp_server.ex --dsn \"host=localhost dbname=erp user=ro\"\n")
