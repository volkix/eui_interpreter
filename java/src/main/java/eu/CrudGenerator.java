package eu;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;

import java.io.IOException;
import java.net.URISyntaxException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.stream.Stream;

/**
 * Schema-Driven Cascading CRUD Application Generator for Euphorix.
 *
 * <p>Reads a standard JSON Schema (Draft-07 / 2020-12) containing arbitrarily nested
 * object/array subschemas (e.g. Kunden -> Rechnungen -> Rechnungsposten) and generates
 * a complete, immediately runnable Euphorix + ESP + SQLite + Migrate web application where:
 * <ul>
 *   <li>Every entity and every nested subschema gets its own direct-entry list view,
 *       create/edit form, cascading detail sub-tables, and JSON REST API.</li>
 *   <li>Users can enter directly at ANY level (e.g. /rechnungen or /rechnungsposten)
 *       with parent dropdowns, full breadcrumbs up to root, and detail tables down to leaves.</li>
 *   <li>Schema migrations (std/migrate.e) create normalized SQLite tables with
 *       {@code ON DELETE CASCADE} foreign keys and indexes.</li>
 * </ul>
 */
public final class CrudGenerator {

    private static final ObjectMapper JSON = new ObjectMapper();

    public static final class FieldSpec {
        public String name;
        public String title;
        public String jsonType;     // string, integer, number, boolean
        public String format;       // date, email, date-time, textarea, ...
        public boolean required;
        public List<String> enumValues = new ArrayList<>();
        public String defaultVal = "";

        public String sqlType() {
            return sqlType(false);
        }

        public String sqlType(boolean isPg) {
            return switch (jsonType) {
                case "integer", "boolean" -> "INTEGER";
                case "number" -> isPg ? "DOUBLE PRECISION" : "REAL";
                default -> "TEXT";
            };
        }

        public String sqlDefault() {
            if ("boolean".equals(jsonType)) {
                return ("true".equalsIgnoreCase(defaultVal) || "1".equals(defaultVal)) ? "1" : "0";
            }
            if ("integer".equals(jsonType) || "number".equals(jsonType)) {
                return defaultVal.isEmpty() ? "0" : defaultVal;
            }
            return "'" + defaultVal.replace("'", "''") + "'";
        }

        public boolean isNumeric() {
            return "integer".equals(jsonType) || "number".equals(jsonType);
        }

        public boolean isBoolean() {
            return "boolean".equals(jsonType);
        }
    }

    public static final class EntitySpec {
        public String name;         // SQL table & URL slug, e.g. "rechnungen"
        public String title;        // Human label, e.g. "Rechnungen"
        public String parentName;   // null for root, else parent entity name
        public String fkColumn;     // null for root, else parentName + "_id"
        public String displayField; // best column to represent this entity in dropdowns/breadcrumbs
        public int depth;           // 0 = root, 1 = child, 2 = grandchild, ...
        public List<FieldSpec> fields = new ArrayList<>();
        public List<EntitySpec> children = new ArrayList<>();
    }

    public static final class Options {
        public String dbBackend = "sqlite"; // "sqlite", "pgsql", "embedded-pgsql"
        public String pgConnStr = "host=localhost port=5432 dbname=euphorix_crud user=postgres password=postgres";
        public int pgPort = 54339;
        public String pgDbName = "euphorix_crud";
        public boolean authEnabled = false;
        public String adminUser = "admin";
        public String adminPass = "admin123";
        public int pageSize = 25;

        public boolean isPg() {
            return "pgsql".equalsIgnoreCase(dbBackend) || "embedded-pgsql".equalsIgnoreCase(dbBackend);
        }

        public boolean isEmbeddedPg() {
            return "embedded-pgsql".equalsIgnoreCase(dbBackend);
        }

        public String dbInclude() {
            return isPg() ? "std/pgsql.e as db" : "std/sqlite.e as db";
        }

        public String migDriver() {
            return isPg() ? "pgsql" : "sqlite";
        }
    }

    private final JsonNode rootSchema;
    private final Options opts;
    private final List<EntitySpec> entities = new ArrayList<>();
    private final Map<String, EntitySpec> entityByName = new LinkedHashMap<>();
    private final Set<String> usedNames = new LinkedHashSet<>();

    public CrudGenerator(JsonNode rootSchema) {
        this(rootSchema, new Options());
    }

    public CrudGenerator(JsonNode rootSchema, Options opts) {
        this.rootSchema = rootSchema;
        this.opts = (opts != null) ? opts : new Options();
    }

    // =========================================================================
    // 1. Recursive JSON Schema Decomposition
    // =========================================================================

    public void parse() throws IOException {
        JsonNode resolved = resolveRef(rootSchema);
        String rootTitle = resolved.has("title") ? resolved.get("title").asText("Eintraege") : "Eintraege";
        String rootName = resolved.has("x-entity")
                ? slugify(resolved.get("x-entity").asText())
                : slugify(rootTitle);
        if (rootName.isEmpty()) rootName = "items";
        parseEntityNode(resolved, rootName, rootTitle, null, 0);
        if (entities.isEmpty()) {
            throw new IOException("Das JSON-Schema enthält keine gültige Objekt-Entität.");
        }
    }

    private EntitySpec parseEntityNode(JsonNode rawNode, String suggestedName, String suggestedTitle,
                                       EntitySpec parent, int depth) {
        JsonNode node = resolveRef(rawNode);
        String baseName = node.has("x-entity") ? slugify(node.get("x-entity").asText()) : slugify(suggestedName);
        if (baseName.isEmpty()) baseName = "entity_" + (entities.size() + 1);
        String uniqueName = baseName;
        int suffix = 2;
        while (usedNames.contains(uniqueName)) {
            uniqueName = baseName + "_" + (suffix++);
        }
        usedNames.add(uniqueName);

        EntitySpec ent = new EntitySpec();
        ent.name = uniqueName;
        ent.title = (suggestedTitle != null && !suggestedTitle.isBlank())
                ? suggestedTitle
                : (node.has("title") ? node.get("title").asText(capitalize(uniqueName)) : capitalize(uniqueName));
        ent.depth = depth;
        if (parent != null) {
            ent.parentName = parent.name;
            ent.fkColumn = parent.name + "_id";
        }

        Set<String> requiredSet = new LinkedHashSet<>();
        if (node.has("required") && node.get("required").isArray()) {
            for (JsonNode r : node.get("required")) {
                requiredSet.add(r.asText());
            }
        }

        // Register parent before children (topological order for SQLite foreign keys!)
        entities.add(ent);
        entityByName.put(ent.name, ent);
        if (parent != null) {
            parent.children.add(ent);
        }

        List<PendingChild> pendingChildren = new ArrayList<>();
        JsonNode props = node.get("properties");
        if (props != null && props.isObject()) {
            var it = props.fields();
            while (it.hasNext()) {
                var e = it.next();
                String propKey = e.getKey();
                if ("id".equalsIgnoreCase(propKey)) continue;
                JsonNode propNode = resolveRef(e.getValue());
                String pType = inferType(propNode);

                if ("array".equals(pType) && propNode.has("items")) {
                    JsonNode items = resolveRef(propNode.get("items"));
                    if ("object".equals(inferType(items)) && items.has("properties")) {
                        String cName = items.has("x-entity") ? items.get("x-entity").asText()
                                : (propNode.has("x-entity") ? propNode.get("x-entity").asText() : propKey);
                        String cTitle = propNode.has("title") ? propNode.get("title").asText()
                                : (items.has("title") ? items.get("title").asText() : capitalize(propKey));
                        pendingChildren.add(new PendingChild(items, cName, cTitle));
                        continue;
                    }
                } else if ("object".equals(pType) && propNode.has("properties")) {
                    String cName = propNode.has("x-entity") ? propNode.get("x-entity").asText() : propKey;
                    String cTitle = propNode.has("title") ? propNode.get("title").asText() : capitalize(propKey);
                    pendingChildren.add(new PendingChild(propNode, cName, cTitle));
                    continue;
                }

                FieldSpec f = new FieldSpec();
                f.name = slugify(propKey);
                if (f.name.isEmpty() || "id".equals(f.name) || (ent.fkColumn != null && ent.fkColumn.equals(f.name))) {
                    continue;
                }
                f.title = propNode.has("title") ? propNode.get("title").asText(capitalize(propKey)) : capitalize(propKey);
                f.jsonType = ("integer".equals(pType) || "number".equals(pType) || "boolean".equals(pType)) ? pType : "string";
                f.format = propNode.has("format") ? propNode.get("format").asText("") : "";
                if (f.format.isEmpty() && propNode.has("maxLength") && propNode.get("maxLength").asInt(0) > 200) {
                    f.format = "textarea";
                }
                f.required = requiredSet.contains(propKey);
                if (propNode.has("enum") && propNode.get("enum").isArray()) {
                    for (JsonNode ev : propNode.get("enum")) {
                        f.enumValues.add(ev.asText());
                    }
                }
                if (propNode.has("default") && !propNode.get("default").isNull()) {
                    f.defaultVal = propNode.get("default").asText("");
                }
                ent.fields.add(f);
            }
        }

        // Determine display field (x-display -> first string field -> first field -> "id")
        if (node.has("x-display")) {
            String xd = slugify(node.get("x-display").asText(""));
            if (hasField(ent, xd)) ent.displayField = xd;
        }
        if (ent.displayField == null) {
            for (FieldSpec f : ent.fields) {
                if ("string".equals(f.jsonType)) {
                    ent.displayField = f.name;
                    break;
                }
            }
        }
        if (ent.displayField == null) {
            ent.displayField = ent.fields.isEmpty() ? "id" : ent.fields.get(0).name;
        }

        for (PendingChild pc : pendingChildren) {
            parseEntityNode(pc.node, pc.name, pc.title, ent, depth + 1);
        }
        return ent;
    }

    private record PendingChild(JsonNode node, String name, String title) {}

    private JsonNode resolveRef(JsonNode node) {
        if (node == null || !node.has("$ref")) return node;
        String ref = node.get("$ref").asText("");
        if (!ref.startsWith("#/")) return node;
        String[] parts = ref.substring(2).split("/");
        JsonNode cur = rootSchema;
        for (String p : parts) {
            if (cur == null) return node;
            cur = cur.get(p);
        }
        return cur != null ? cur : node;
    }

    private static String inferType(JsonNode n) {
        if (n == null) return "string";
        if (n.has("type")) {
            JsonNode t = n.get("type");
            if (t.isTextual()) return t.asText("string");
            if (t.isArray()) {
                for (JsonNode el : t) {
                    if (!"null".equals(el.asText())) return el.asText("string");
                }
            }
        }
        if (n.has("properties")) return "object";
        if (n.has("items")) return "array";
        return "string";
    }

    private static boolean hasField(EntitySpec ent, String name) {
        for (FieldSpec f : ent.fields) {
            if (f.name.equals(name)) return true;
        }
        return false;
    }

    // =========================================================================
    // 2. Code & File Generation
    // =========================================================================

    public void generate(Path outDir) throws IOException {
        Files.createDirectories(outDir.resolve("www"));
        Files.createDirectories(outDir.resolve("www/css"));
        Files.createDirectories(outDir.resolve("www/lib2"));
        Files.createDirectories(outDir.resolve("lib"));
        Files.createDirectories(outDir.resolve("migrations"));
        Files.createDirectories(outDir.resolve("data"));

        String appTitle = entities.get(0).title + " – CRUD Suite";

        // 0. Copy genuine VS-UI static assets (html/css & html/lib2) so the generated app is 100% self-contained
        copyVsuiAssets(outDir.resolve("www"));

        // 1. SQLite migration (with foreign keys & ON DELETE CASCADE)
        Files.writeString(outDir.resolve("migrations/001_initial_schema.sql"), buildMigrationSql(), StandardCharsets.UTF_8);

        // 2. Shared DB, VS-UI layout & Breadcrumb helper library (lib/crud_db.e)
        Files.writeString(outDir.resolve("lib/crud_db.e"), buildCrudDbLib(outDir), StandardCharsets.UTF_8);

        // 3. Standalone DB initializer script (init_db.ex)
        Files.writeString(outDir.resolve("init_db.ex"), buildInitDbScript(), StandardCharsets.UTF_8);

        // 4. httpd.json configuration
        Files.writeString(outDir.resolve("httpd.json"), buildHttpdJson(), StandardCharsets.UTF_8);

        // 5. VS-UI CRUD layout supplement stylesheet & PWA manifest
        Files.writeString(outDir.resolve("www/css/crud-vsui.css"), buildCrudVsuiStylesheet(), StandardCharsets.UTF_8);
        Files.writeString(outDir.resolve("www/manifest.json"), buildManifestJson(appTitle), StandardCharsets.UTF_8);

        // 6. Dashboard (www/index.esp) built with std/vsui.e
        Files.writeString(outDir.resolve("www/index.esp"), buildDashboardEsp(appTitle), StandardCharsets.UTF_8);

        // 6b. Optional Login & Logout pages (--auth)
        if (opts.authEnabled) {
            Files.writeString(outDir.resolve("www/login.esp"), buildLoginEsp(appTitle), StandardCharsets.UTF_8);
            Files.writeString(outDir.resolve("www/logout.esp"), buildLogoutEsp(), StandardCharsets.UTF_8);
        }

        // 7. For EVERY entity & subschema: List View, Master-Detail Form (std/vsui.e), JSON REST API & CSV/XLSX/PDF Export
        for (EntitySpec ent : entities) {
            Files.writeString(outDir.resolve("www/" + ent.name + ".esp"), buildListEsp(ent, appTitle), StandardCharsets.UTF_8);
            Files.writeString(outDir.resolve("www/" + ent.name + "_form.esp"), buildFormEsp(ent, appTitle), StandardCharsets.UTF_8);
            Files.writeString(outDir.resolve("www/api_" + ent.name + ".esp"), buildApiEsp(ent), StandardCharsets.UTF_8);
            Files.writeString(outDir.resolve("www/export_" + ent.name + ".esp"), buildExportEsp(ent, appTitle), StandardCharsets.UTF_8);
        }

        // 8. README.md
        Files.writeString(outDir.resolve("README.md"), buildReadme(appTitle), StandardCharsets.UTF_8);
    }

    private void copyVsuiAssets(Path wwwDir) throws IOException {
        Path htmlDir = locateVsuiHtmlDir();
        if (htmlDir == null) {
            throw new IOException("VS-UI Asset-Verzeichnis (html/css & html/lib2) nicht gefunden. Bitte VSUI_STATIC_DIR setzen.");
        }
        Path cssSrc = htmlDir.resolve("css");
        Path lib2Src = htmlDir.resolve("lib2");
        if (Files.isDirectory(cssSrc)) {
            copyDirectory(cssSrc, wwwDir.resolve("css"));
        }
        if (Files.isDirectory(lib2Src)) {
            copyDirectory(lib2Src, wwwDir.resolve("lib2"));
        }
    }

    private static Path locateVsuiHtmlDir() {
        List<Path> candidates = new ArrayList<>();
        String prop = System.getProperty("vsui.static.dir");
        if (prop != null && !prop.isBlank()) candidates.add(Path.of(prop));
        String env1 = System.getenv("VSUI_STATIC_DIR");
        if (env1 != null && !env1.isBlank()) candidates.add(Path.of(env1));
        String env2 = System.getenv("EUPHORIX_HTML");
        if (env2 != null && !env2.isBlank()) candidates.add(Path.of(env2));
        candidates.add(Path.of("html"));
        candidates.add(Path.of("../html"));
        try {
            Path jarLoc = Path.of(CrudGenerator.class.getProtectionDomain().getCodeSource().getLocation().toURI());
            Path base = Files.isRegularFile(jarLoc) ? jarLoc.getParent() : jarLoc;
            if (base != null) {
                candidates.add(base.resolve("html"));
                if (base.getParent() != null) candidates.add(base.getParent().resolve("html"));
            }
        } catch (URISyntaxException | SecurityException ignored) {}
        candidates.add(Path.of("/home/volkix/prj/intpret/html"));

        for (Path p : candidates) {
            if (p != null && Files.isDirectory(p.resolve("css")) && Files.isDirectory(p.resolve("lib2"))) {
                return p.toAbsolutePath().normalize();
            }
        }
        return null;
    }

    private static void copyDirectory(Path src, Path dst) throws IOException {
        try (Stream<Path> walk = Files.walk(src)) {
            for (Path s : walk.toList()) {
                Path rel = src.relativize(s);
                Path target = dst.resolve(rel);
                if (Files.isDirectory(s)) {
                    Files.createDirectories(target);
                } else {
                    Files.createDirectories(target.getParent());
                    Files.copy(s, target, StandardCopyOption.REPLACE_EXISTING);
                }
            }
        }
    }

    private static String buildManifestJson(String appTitle) {
        return "{\n"
                + "  \"name\": \"" + escEu(appTitle) + "\",\n"
                + "  \"short_name\": \"Euphorix CRUD\",\n"
                + "  \"display\": \"standalone\",\n"
                + "  \"theme_color\": \"#41518b\",\n"
                + "  \"background_color\": \"#ffffff\"\n"
                + "}\n";
    }

    private String buildMigrationSql() {
        boolean isPg = opts.isPg();
        StringBuilder sb = new StringBuilder();
        sb.append("-- Automatisch generiert vom Euphorix JSON-Schema CRUD-Generator (")
          .append(isPg ? "PostgreSQL" : "SQLite").append(")\n");
        if (!isPg) {
            sb.append("PRAGMA foreign_keys = ON;\n\n");
        } else {
            sb.append("\n");
        }
        if (opts.authEnabled) {
            sb.append("CREATE TABLE IF NOT EXISTS crud_users (\n");
            sb.append(isPg ? "    id SERIAL PRIMARY KEY,\n" : "    id INTEGER PRIMARY KEY AUTOINCREMENT,\n");
            sb.append("    username TEXT NOT NULL UNIQUE,\n");
            sb.append("    password_hash TEXT NOT NULL,\n");
            sb.append("    role TEXT NOT NULL DEFAULT 'admin'\n");
            sb.append(");\n\n");
        }
        for (EntitySpec ent : entities) {
            sb.append("CREATE TABLE IF NOT EXISTS ").append(ent.name).append(" (\n");
            sb.append(isPg ? "    id SERIAL PRIMARY KEY" : "    id INTEGER PRIMARY KEY AUTOINCREMENT");
            if (ent.fkColumn != null) {
                sb.append(",\n    ").append(ent.fkColumn)
                  .append(" INTEGER NOT NULL REFERENCES ").append(ent.parentName).append("(id) ON DELETE CASCADE");
            }
            for (FieldSpec f : ent.fields) {
                sb.append(",\n    ").append(f.name).append(" ").append(f.sqlType(isPg))
                  .append(" NOT NULL DEFAULT ").append(f.sqlDefault());
            }
            sb.append("\n);\n");
            if (ent.fkColumn != null) {
                sb.append("CREATE INDEX IF NOT EXISTS idx_").append(ent.name).append("_").append(ent.fkColumn)
                  .append(" ON ").append(ent.name).append("(").append(ent.fkColumn).append(");\n");
            }
            sb.append("\n");
        }
        return sb.toString();
    }

    private String buildCrudDbLib(Path outDir) {
        String absOut = outDir.toAbsolutePath().normalize().toString().replace("\\", "\\\\").replace("\"", "\\\"");
        boolean isPg = opts.isPg();
        StringBuilder sb = new StringBuilder();
        sb.append("-- Automatisch generierte DB-, Migrations- & VS-UI Layout-Bibliothek (lib/crud_db.e)\n");
        sb.append("namespace crud_db\n\n");
        sb.append("include ").append(opts.dbInclude()).append("\n");
        sb.append("include std/migrate.e as mig\n");
        sb.append("include std/esp.e as esp\n");
        sb.append("include std/text.e as text\n");
        sb.append("include std/vsui.e as vsui\n");
        if (opts.authEnabled) {
            sb.append("include std/auth.e as auth\n");
            sb.append("include std/json.e as json\n");
        }
        sb.append("\n");
        sb.append("public constant APP_DIR = \"").append(absOut).append("\"\n");
        sb.append("public constant DB_BACKEND = \"").append(escEu(opts.dbBackend)).append("\"\n");
        sb.append("public constant DB_PATH = APP_DIR & \"/data/app.db\"\n");
        sb.append("public constant PG_DATA_DIR = APP_DIR & \"/data/pgdata\"\n");
        sb.append("public constant PG_PORT = ").append(opts.pgPort).append("\n");
        sb.append("public constant PG_DB_NAME = \"").append(escEu(opts.pgDbName)).append("\"\n");
        sb.append("public constant PG_CONN_STR = \"").append(escEu(opts.pgConnStr)).append("\"\n");
        sb.append("public constant MIG_DIR = APP_DIR & \"/migrations\"\n");
        sb.append("public constant DEFAULT_PAGE_SIZE = ").append(Math.max(1, opts.pageSize)).append("\n");
        if (opts.authEnabled) {
            String authSecret = java.util.UUID.randomUUID().toString().replace("-", "")
                    + java.util.UUID.randomUUID().toString().replace("-", "");
            sb.append("public constant AUTH_ENABLED = 1\n");
            sb.append("public constant AUTH_SECRET = \"").append(authSecret).append("\"\n");
            sb.append("public constant DEFAULT_ADMIN_USER = \"").append(escEu(opts.adminUser)).append("\"\n");
            sb.append("public constant DEFAULT_ADMIN_PASS = \"").append(escEu(opts.adminPass)).append("\"\n");
        } else {
            sb.append("public constant AUTH_ENABLED = 0\n");
        }
        sb.append("\n");

        sb.append("integer db_migrated = 0\n");
        if (isPg) {
            sb.append("integer pg_pool_id = 0\n");
            sb.append("integer pg_embedded_srv = 0\n");
        }
        sb.append("\n");

        if (opts.isEmbeddedPg()) {
            sb.append("public function open_app_db()\n");
            sb.append("    if pg_pool_id <= 0 then\n");
            sb.append("        sequence srv = db:embedded_start(PG_DATA_DIR, PG_PORT, PG_DB_NAME)\n");
            sb.append("        if length(srv) < 4 or srv[db:EMB_OK] = 0 then return 0 end if\n");
            sb.append("        pg_embedded_srv = srv[db:EMB_SRV_ID]\n");
            sb.append("        pg_pool_id = db:pool_open(srv[db:EMB_CONNINFO], 16)\n");
            sb.append("        if pg_pool_id <= 0 then return 0 end if\n");
            sb.append("    end if\n");
            sb.append("    integer conn = db:pool_acquire(pg_pool_id, 5000)\n");
            sb.append("    if conn <= 0 then return 0 end if\n");
            sb.append("    if not db_migrated then\n");
            sb.append("        sequence mr = mig:up(\"pgsql\", conn, MIG_DIR)\n");
            sb.append("        if mr[mig:RES_OK] then\n");
            sb.append("            db_migrated = 1\n");
            if (opts.authEnabled) {
                sb.append("            seed_admin_user(conn)\n");
            }
            sb.append("        end if\n");
            sb.append("    end if\n");
            sb.append("    return conn\n");
            sb.append("end function\n\n");
            sb.append("public procedure close_app_db(integer conn)\n");
            sb.append("    if conn > 0 and pg_pool_id > 0 then\n");
            sb.append("        integer r = db:pool_release(pg_pool_id, conn)\n");
            sb.append("    elsif conn > 0 then\n");
            sb.append("        integer r = db:close(conn)\n");
            sb.append("    end if\n");
            sb.append("end procedure\n\n");
            sb.append("public procedure shutdown_embedded_db()\n");
            sb.append("    if pg_pool_id > 0 then\n");
            sb.append("        integer r1 = db:pool_close(pg_pool_id)\n");
            sb.append("        pg_pool_id = 0\n");
            sb.append("    end if\n");
            sb.append("    if pg_embedded_srv > 0 then\n");
            sb.append("        integer r2 = db:embedded_stop(pg_embedded_srv)\n");
            sb.append("        pg_embedded_srv = 0\n");
            sb.append("    end if\n");
            sb.append("end procedure\n\n");
        } else if (isPg) {
            sb.append("public function open_app_db()\n");
            sb.append("    if pg_pool_id <= 0 then\n");
            sb.append("        pg_pool_id = db:pool_open(PG_CONN_STR, 16)\n");
            sb.append("        if pg_pool_id <= 0 then return 0 end if\n");
            sb.append("    end if\n");
            sb.append("    integer conn = db:pool_acquire(pg_pool_id, 5000)\n");
            sb.append("    if conn <= 0 then return 0 end if\n");
            sb.append("    if not db_migrated then\n");
            sb.append("        sequence mr = mig:up(\"pgsql\", conn, MIG_DIR)\n");
            sb.append("        if mr[mig:RES_OK] then\n");
            sb.append("            db_migrated = 1\n");
            if (opts.authEnabled) {
                sb.append("            seed_admin_user(conn)\n");
            }
            sb.append("        end if\n");
            sb.append("    end if\n");
            sb.append("    return conn\n");
            sb.append("end function\n\n");
            sb.append("public procedure close_app_db(integer conn)\n");
            sb.append("    if conn > 0 and pg_pool_id > 0 then\n");
            sb.append("        integer r = db:pool_release(pg_pool_id, conn)\n");
            sb.append("    elsif conn > 0 then\n");
            sb.append("        integer r = db:close(conn)\n");
            sb.append("    end if\n");
            sb.append("end procedure\n\n");
        } else {
            sb.append("public function open_app_db()\n");
            sb.append("    integer conn = db:open(DB_PATH)\n");
            sb.append("    if conn <= 0 then return 0 end if\n");
            sb.append("    integer fk = db:exec(conn, \"PRAGMA foreign_keys = ON\")\n");
            sb.append("    if not db_migrated then\n");
            sb.append("        sequence mr = mig:up(\"sqlite\", conn, MIG_DIR)\n");
            sb.append("        if mr[mig:RES_OK] then\n");
            sb.append("            db_migrated = 1\n");
            if (opts.authEnabled) {
                sb.append("            seed_admin_user(conn)\n");
            }
            sb.append("        end if\n");
            sb.append("    end if\n");
            sb.append("    return conn\n");
            sb.append("end function\n\n");
            sb.append("public procedure close_app_db(integer conn)\n");
            sb.append("    if conn > 0 then\n");
            sb.append("        integer r = db:close(conn)\n");
            sb.append("    end if\n");
            sb.append("end procedure\n\n");
        }

        if (opts.authEnabled) {
            sb.append("procedure seed_admin_user(integer conn)\n");
            sb.append("    integer cnt = to_int(db:query_value(conn, \"SELECT COUNT(*) FROM crud_users\", {}, 0), 0)\n");
            sb.append("    if cnt = 0 then\n");
            sb.append("        sequence ph = auth:hash_password(DEFAULT_ADMIN_PASS)\n");
            sb.append("        integer r = db:exec(conn, \"INSERT INTO crud_users (username, password_hash, role) VALUES (?, ?, ?)\", {DEFAULT_ADMIN_USER, ph, \"admin\"})\n");
            sb.append("    end if\n");
            sb.append("end procedure\n\n");

            sb.append("public function current_user(sequence ctx)\n");
            sb.append("    object cookies = esp:ctx_get(ctx, \"cookies\", {})\n");
            sb.append("    if not sequence(cookies) then return \"\" end if\n");
            sb.append("    sequence tok = esp:ctx_get(cookies, \"crud_session\", \"\")\n");
            sb.append("    if length(tok) = 0 then return \"\" end if\n");
            sb.append("    sequence vr = auth:verify_jwt(tok, AUTH_SECRET)\n");
            sb.append("    if not vr[1] then return \"\" end if\n");
            sb.append("    sequence pr = json:parse(vr[2])\n");
            sb.append("    if length(pr) < 2 or not pr[1] or not json:is_object(pr[2]) then return \"\" end if\n");
            sb.append("    object u = json:get(pr[2], \"user\", \"\")\n");
            sb.append("    if not sequence(u) then return \"\" end if\n");
            sb.append("    return u\n");
            sb.append("end function\n\n");

            sb.append("public function require_auth(sequence ctx, integer is_api = 0)\n");
            sb.append("    sequence u = current_user(ctx)\n");
            sb.append("    if length(u) > 0 then return 1 end if\n");
            sb.append("    if is_api then\n");
            sb.append("        esp:set_status(401)\n");
            sb.append("        esp:set_content_type(\"application/json; charset=utf-8\")\n");
            sb.append("    else\n");
            sb.append("        esp:redirect(\"/login\", 302)\n");
            sb.append("    end if\n");
            sb.append("    return 0\n");
            sb.append("end function\n\n");

            sb.append("public function make_csrf(sequence ctx)\n");
            sb.append("    return esp:csrf_token(AUTH_SECRET, current_user(ctx), 7200)\n");
            sb.append("end function\n\n");

            sb.append("public function check_csrf(sequence ctx)\n");
            sb.append("    sequence tok = esp:ctx_get(ctx, \"_csrf\", \"\")\n");
            sb.append("    return esp:verify_csrf(tok, AUTH_SECRET, current_user(ctx))\n");
            sb.append("end function\n\n");
        }

        sb.append("public function to_int(object v, integer def_val = 0)\n");
        sb.append("    if atom(v) then return floor(v) end if\n");
        sb.append("    if sequence(v) then\n");
        sb.append("        sequence s = text:trim(v)\n");
        sb.append("        if length(s) > 0 then\n");
        sb.append("            if find(',', s) = 0 and find('.', s) > 0 then\n");
        sb.append("                integer ok3 = 1\n");
        sb.append("                integer seg = 0\n");
        sb.append("                integer seen_dot = 0\n");
        sb.append("                sequence stripped = \"\"\n");
        sb.append("                for si = 1 to length(s) do\n");
        sb.append("                    integer c = s[si]\n");
        sb.append("                    if c = '.' then\n");
        sb.append("                        if seen_dot and seg != 3 then ok3 = 0 end if\n");
        sb.append("                        seen_dot = 1\n");
        sb.append("                        seg = 0\n");
        sb.append("                    elsif (c >= '0' and c <= '9') or (si = 1 and (c = '-' or c = '+')) then\n");
        sb.append("                        stripped &= c\n");
        sb.append("                        if c >= '0' and c <= '9' then seg += 1 end if\n");
        sb.append("                    end if\n");
        sb.append("                end for\n");
        sb.append("                if ok3 and seen_dot and seg = 3 then s = stripped end if\n");
        sb.append("            end if\n");
        sb.append("            return floor(esp:parse_num_de(s, def_val))\n");
        sb.append("        end if\n");
        sb.append("    end if\n");
        sb.append("    return def_val\n");
        sb.append("end function\n\n");

        sb.append("public function to_num(object v, atom def_val = 0.0)\n");
        sb.append("    if atom(v) then return v end if\n");
        sb.append("    if sequence(v) and length(text:trim(v)) > 0 then\n");
        sb.append("        return esp:parse_num_de(v, def_val)\n");
        sb.append("    end if\n");
        sb.append("    return def_val\n");
        sb.append("end function\n\n");

        sb.append("public function to_bool(object v)\n");
        sb.append("    if atom(v) then return (v != 0) end if\n");
        sb.append("    sequence s = text:lower(text:trim(v))\n");
        sb.append("    return equal(s, \"1\") or equal(s, \"true\") or equal(s, \"on\") or equal(s, \"yes\") or equal(s, \"ja\")\n");
        sb.append("end function\n\n");

        sb.append("public function render_nav(sequence active_entity, sequence app_title)\n");
        sb.append("    sequence h = \"<header class=\\\"vs-crud-topbar\\\"><div class=\\\"vs-crud-topbar-left\\\">\"\n");
        sb.append("    h &= \"<a class=\\\"vs-crud-brand\\\" href=\\\"/\\\">\" & esp:escape_html(app_title) & \"</a><nav class=\\\"vs-crud-nav\\\">\"\n");
        sb.append("    sequence cls_dash = \"\"\n");
        sb.append("    if equal(active_entity, \"dashboard\") then cls_dash = \" active\" end if\n");
        sb.append("    h &= \"<a class=\\\"vs-crud-nav-item\" & cls_dash & \"\\\" href=\\\"/\\\">Dashboard</a>\"\n");
        for (EntitySpec ent : entities) {
            sb.append("    if equal(active_entity, \"").append(ent.name).append("\") then\n");
            sb.append("        h &= \"<a class=\\\"vs-crud-nav-item active\\\" href=\\\"/").append(ent.name).append("\\\">").append(escEu(ent.title)).append("</a>\"\n");
            sb.append("    else\n");
            sb.append("        h &= \"<a class=\\\"vs-crud-nav-item\\\" href=\\\"/").append(ent.name).append("\\\">").append(escEu(ent.title)).append("</a>\"\n");
            sb.append("    end if\n");
        }
        if (opts.authEnabled) {
            sb.append("    h &= \"</nav></div><div class=\\\"vs-crud-topbar-right\\\"><a class=\\\"vs-button vs-btn-sm vs-btn-secondary\\\" href=\\\"/logout\\\">Abmelden</a>\" & vsui:theme_toggle() & \"</div></header>\"\n");
        } else {
            sb.append("    h &= \"</nav></div><div class=\\\"vs-crud-topbar-right\\\">\" & vsui:theme_toggle() & \"</div></header>\"\n");
        }
        sb.append("    return h\n");
        sb.append("end function\n\n");

        sb.append("public function render_page(sequence page_title, sequence active_entity, sequence app_title, sequence body_html, sequence toast_msg = \"\", sequence toast_type = \"success\")\n");
        sb.append("    sequence del_body = \"<p id=\\\"crud_del_msg\\\" class=\\\"vs-crud-del-msg\\\">Möchten Sie diesen Datensatz wirklich löschen?</p>\"\n");
        sb.append("    del_body &= \"<div id=\\\"crud_del_warn\\\" class=\\\"vs-alert vs-alert-err\\\" style=\\\"display:none; margin-top:10px;\\\"></div>\"\n");
        sb.append("    del_body &= \"<form id=\\\"crud_del_form\\\" method=\\\"POST\\\" action=\\\"\\\">\"\n");
        sb.append("    del_body &= \"<input type=\\\"hidden\\\" name=\\\"action\\\" value=\\\"delete\\\">\"\n");
        sb.append("    del_body &= \"<input type=\\\"hidden\\\" name=\\\"id\\\" id=\\\"crud_del_id\\\" value=\\\"\\\">\"\n");
        sb.append("    del_body &= \"<div id=\\\"crud_del_extra\\\"></div></form>\"\n");
        sb.append("    sequence del_footer = \"<button type=\\\"button\\\" class=\\\"vs-button vs-btn-secondary\\\" data-vs-close=\\\"mdl_crud_delete\\\">Abbrechen</button>\"\n");
        sb.append("    del_footer &= \"<button type=\\\"submit\\\" form=\\\"crud_del_form\\\" class=\\\"vs-button vs-btn-danger\\\">🗑 Endgültig löschen</button>\"\n");
        sb.append("    sequence del_modal = vsui:modal(\"mdl_crud_delete\", \"Löschen bestätigen\", del_body, del_footer, {{\"max_width\", \"470px\"}})\n\n");

        sb.append("    sequence crud_js = \"<script>\\n\"\n");
        sb.append("    crud_js &= \"async function crudRefreshPanel(panelId) {\\n\"\n");
        sb.append("    crud_js &= \"  if (!panelId) return false;\\n\"\n");
        sb.append("    crud_js &= \"  var cur = document.getElementById(panelId);\\n\"\n");
        sb.append("    crud_js &= \"  if (!cur) return false;\\n\"\n");
        sb.append("    crud_js &= \"  try {\\n\"\n");
        sb.append("    crud_js &= \"    var res = await fetch(window.location.pathname + window.location.search, { headers: { 'X-Requested-With': 'XMLHttpRequest' } });\\n\"\n");
        sb.append("    crud_js &= \"    if (!res.ok) return false;\\n\"\n");
        sb.append("    crud_js &= \"    var html = await res.text();\\n\"\n");
        sb.append("    crud_js &= \"    var doc = new DOMParser().parseFromString(html, 'text/html');\\n\"\n");
        sb.append("    crud_js &= \"    var fresh = doc.getElementById(panelId);\\n\"\n");
        sb.append("    crud_js &= \"    if (!fresh) return false;\\n\"\n");
        sb.append("    crud_js &= \"    cur.replaceWith(fresh);\\n\"\n");
        sb.append("    crud_js &= \"    if (window.initVsGrids) window.initVsGrids(fresh);\\n\"\n");
        sb.append("    crud_js &= \"    if (window.initVsNumInputs) window.initVsNumInputs(fresh);\\n\"\n");
        sb.append("    crud_js &= \"    if (window.initVsTooltips) window.initVsTooltips(fresh);\\n\"\n");
        sb.append("    crud_js &= \"    return true;\\n\"\n");
        sb.append("    crud_js &= \"  } catch (e) { return false; }\\n\"\n");
        sb.append("    crud_js &= \"}\\n\"\n");
        sb.append("    crud_js &= \"document.addEventListener('click', function(ev) {\\n\"\n");
        sb.append("    crud_js &= \"  var delBtn = ev.target.closest('[data-crud-delete]');\\n\"\n");
        sb.append("    crud_js &= \"  if (delBtn) {\\n\"\n");
        sb.append("    crud_js &= \"    ev.preventDefault();\\n\"\n");
        sb.append("    crud_js &= \"    var form = document.getElementById('crud_del_form');\\n\"\n");
        sb.append("    crud_js &= \"    var idEl = document.getElementById('crud_del_id');\\n\"\n");
        sb.append("    crud_js &= \"    var msgEl = document.getElementById('crud_del_msg');\\n\"\n");
        sb.append("    crud_js &= \"    var warnEl = document.getElementById('crud_del_warn');\\n\"\n");
        sb.append("    crud_js &= \"    var extraEl = document.getElementById('crud_del_extra');\\n\"\n");
        sb.append("    crud_js &= \"    form.action = delBtn.getAttribute('data-del-action') || '';\\n\"\n");
        sb.append("    crud_js &= \"    form.dataset.delApi = delBtn.getAttribute('data-del-api') || '';\\n\"\n");
        sb.append("    crud_js &= \"    form.dataset.delPanel = delBtn.getAttribute('data-del-panel') || '';\\n\"\n");
        sb.append("    crud_js &= \"    idEl.value = delBtn.getAttribute('data-del-id') || '';\\n\"\n");
        sb.append("    crud_js &= \"    var lbl = delBtn.getAttribute('data-del-label') || 'diesen Eintrag';\\n\"\n");
        sb.append("    crud_js &= \"    msgEl.textContent = 'Möchten Sie „' + lbl + '“ wirklich unwiderruflich löschen?';\\n\"\n");
        sb.append("    crud_js &= \"    var warn = delBtn.getAttribute('data-del-warn') || '';\\n\"\n");
        sb.append("    crud_js &= \"    if (warn) { warnEl.textContent = warn; warnEl.style.display = 'block'; } else { warnEl.style.display = 'none'; }\\n\"\n");
        sb.append("    crud_js &= \"    extraEl.innerHTML = '';\\n\"\n");
        sb.append("    crud_js &= \"    var ret = delBtn.getAttribute('data-del-return') || '';\\n\"\n");
        sb.append("    crud_js &= \"    if (ret) { var i1 = document.createElement('input'); i1.type='hidden'; i1.name='return_to'; i1.value=ret; extraEl.appendChild(i1); }\\n\"\n");
        sb.append("    crud_js &= \"    var fkn = delBtn.getAttribute('data-del-fk-name') || '';\\n\"\n");
        sb.append("    crud_js &= \"    var fkv = delBtn.getAttribute('data-del-fk-val') || '';\\n\"\n");
        sb.append("    crud_js &= \"    if (fkn && fkv) { var i2 = document.createElement('input'); i2.type='hidden'; i2.name=fkn; i2.value=fkv; extraEl.appendChild(i2); }\\n\"\n");
        sb.append("    crud_js &= \"    if (window.vsModalOpen) window.vsModalOpen('mdl_crud_delete'); else document.getElementById('mdl_crud_delete').style.display='flex';\\n\"\n");
        sb.append("    crud_js &= \"    return;\\n\"\n");
        sb.append("    crud_js &= \"  }\\n\"\n");
        sb.append("    crud_js &= \"  var newBtn = ev.target.closest('[data-crud-modal-new]');\\n\"\n");
        sb.append("    crud_js &= \"  if (newBtn) {\\n\"\n");
        sb.append("    crud_js &= \"    ev.preventDefault();\\n\"\n");
        sb.append("    crud_js &= \"    var mid = newBtn.getAttribute('data-crud-modal-new');\\n\"\n");
        sb.append("    crud_js &= \"    var modal = document.getElementById(mid);\\n\"\n");
        sb.append("    crud_js &= \"    if (!modal) return;\\n\"\n");
        sb.append("    crud_js &= \"    if (window.initVsNumInputs) window.initVsNumInputs(modal);\\n\"\n");
        sb.append("    crud_js &= \"    var errEl = modal.querySelector('.vs-modal-err'); if (errEl) { errEl.textContent=''; errEl.style.display='none'; }\\n\"\n");
        sb.append("    crud_js &= \"    var titleEl = document.getElementById(mid + '_title');\\n\"\n");
        sb.append("    crud_js &= \"    if (titleEl) titleEl.textContent = newBtn.getAttribute('data-modal-title') || 'Neuer Eintrag';\\n\"\n");
        sb.append("    crud_js &= \"    var mForm = modal.querySelector('form');\\n\"\n");
        sb.append("    crud_js &= \"    if (mForm) {\\n\"\n");
        sb.append("    crud_js &= \"      mForm.querySelectorAll('input[name], select[name], textarea[name]').forEach(function(inp) {\\n\"\n");
        sb.append("    crud_js &= \"        if (!inp.hasAttribute('data-init-saved')) {\\n\"\n");
        sb.append("    crud_js &= \"          inp.setAttribute('data-init-saved', '1');\\n\"\n");
        sb.append("    crud_js &= \"          inp.setAttribute('data-init-val', inp.type === 'checkbox' ? (inp.checked ? '1' : '0') : inp.value);\\n\"\n");
        sb.append("    crud_js &= \"        }\\n\"\n");
        sb.append("    crud_js &= \"      });\\n\"\n");
        sb.append("    crud_js &= \"      mForm.reset();\\n\"\n");
        sb.append("    crud_js &= \"    }\\n\"\n");
        sb.append("    crud_js &= \"    var recIdEl = modal.querySelector('input[name=\\\"id\\\"]');\\n\"\n");
        sb.append("    crud_js &= \"    if (recIdEl) recIdEl.value = '0';\\n\"\n");
        sb.append("    crud_js &= \"    modal.querySelectorAll('input[name], select[name], textarea[name]').forEach(function(inp) {\\n\"\n");
        sb.append("    crud_js &= \"      if (inp.type === 'hidden') return;\\n\"\n");
        sb.append("    crud_js &= \"      var initV = inp.getAttribute('data-init-val');\\n\"\n");
        sb.append("    crud_js &= \"      if (initV === null) return;\\n\"\n");
        sb.append("    crud_js &= \"      if (inp.type === 'checkbox') { inp.checked = (initV === '1'); }\\n\"\n");
        sb.append("    crud_js &= \"      else if (typeof inp.setValue === 'function') { inp.setValue(initV); }\\n\"\n");
        sb.append("    crud_js &= \"      else { inp.value = initV; }\\n\"\n");
        sb.append("    crud_js &= \"    });\\n\"\n");
        sb.append("    crud_js &= \"    if (window.vsModalOpen) window.vsModalOpen(mid); else modal.style.display='flex';\\n\"\n");
        sb.append("    crud_js &= \"    return;\\n\"\n");
        sb.append("    crud_js &= \"  }\\n\"\n");
        sb.append("    crud_js &= \"  var editBtn = ev.target.closest('[data-crud-modal-edit]');\\n\"\n");
        sb.append("    crud_js &= \"  if (editBtn) {\\n\"\n");
        sb.append("    crud_js &= \"    ev.preventDefault();\\n\"\n");
        sb.append("    crud_js &= \"    var mid = editBtn.getAttribute('data-crud-modal-edit');\\n\"\n");
        sb.append("    crud_js &= \"    var modal = document.getElementById(mid);\\n\"\n");
        sb.append("    crud_js &= \"    if (!modal) return;\\n\"\n");
        sb.append("    crud_js &= \"    if (window.initVsNumInputs) window.initVsNumInputs(modal);\\n\"\n");
        sb.append("    crud_js &= \"    modal.querySelectorAll('input[name], select[name], textarea[name]').forEach(function(inp) {\\n\"\n");
        sb.append("    crud_js &= \"      if (!inp.hasAttribute('data-init-saved')) {\\n\"\n");
        sb.append("    crud_js &= \"        inp.setAttribute('data-init-saved', '1');\\n\"\n");
        sb.append("    crud_js &= \"        inp.setAttribute('data-init-val', inp.type === 'checkbox' ? (inp.checked ? '1' : '0') : inp.value);\\n\"\n");
        sb.append("    crud_js &= \"      }\\n\"\n");
        sb.append("    crud_js &= \"    });\\n\"\n");
        sb.append("    crud_js &= \"    var errEl = modal.querySelector('.vs-modal-err'); if (errEl) { errEl.textContent=''; errEl.style.display='none'; }\\n\"\n");
        sb.append("    crud_js &= \"    var titleEl = document.getElementById(mid + '_title');\\n\"\n");
        sb.append("    crud_js &= \"    if (titleEl) titleEl.textContent = editBtn.getAttribute('data-modal-title') || 'Eintrag bearbeiten';\\n\"\n");
        sb.append("    crud_js &= \"    var recIdEl = modal.querySelector('input[name=\\\"id\\\"]');\\n\"\n");
        sb.append("    crud_js &= \"    if (recIdEl) recIdEl.value = editBtn.getAttribute('data-row-id') || '0';\\n\"\n");
        sb.append("    crud_js &= \"    modal.querySelectorAll('input[name], select[name], textarea[name]').forEach(function(inp) {\\n\"\n");
        sb.append("    crud_js &= \"      if (inp.type === 'hidden') return;\\n\"\n");
        sb.append("    crud_js &= \"      var attr = 'data-f-' + inp.name;\\n\"\n");
        sb.append("    crud_js &= \"      if (!editBtn.hasAttribute(attr)) return;\\n\"\n");
        sb.append("    crud_js &= \"      var val = editBtn.getAttribute(attr);\\n\"\n");
        sb.append("    crud_js &= \"      if (inp.type === 'checkbox') { inp.checked = (val === '1' || val === 'true'); }\\n\"\n");
        sb.append("    crud_js &= \"      else if (inp.tagName === 'SELECT') {\\n\"\n");
        sb.append("    crud_js &= \"        inp.value = val;\\n\"\n");
        sb.append("    crud_js &= \"        if (inp.value !== val) {\\n\"\n");
        sb.append("    crud_js &= \"          var numVal = parseFloat(String(val).replace(/\\./g, '').replace(',', '.'));\\n\"\n");
        sb.append("    crud_js &= \"          for (var oi = 0; oi < inp.options.length; oi++) {\\n\"\n");
        sb.append("    crud_js &= \"            var ov = inp.options[oi].value;\\n\"\n");
        sb.append("    crud_js &= \"            if (ov.trim() === String(val).trim() || (!isNaN(numVal) && parseFloat(ov.replace(',', '.')) === numVal)) {\\n\"\n");
        sb.append("    crud_js &= \"              inp.selectedIndex = oi; break;\\n\"\n");
        sb.append("    crud_js &= \"            }\\n\"\n");
        sb.append("    crud_js &= \"          }\\n\"\n");
        sb.append("    crud_js &= \"        }\\n\"\n");
        sb.append("    crud_js &= \"      }\\n\"\n");
        sb.append("    crud_js &= \"      else if (typeof inp.setValue === 'function') { inp.setValue(val); }\\n\"\n");
        sb.append("    crud_js &= \"      else { inp.value = val; }\\n\"\n");
        sb.append("    crud_js &= \"    });\\n\"\n");
        sb.append("    crud_js &= \"    if (window.vsModalOpen) window.vsModalOpen(mid); else modal.style.display='flex';\\n\"\n");
        sb.append("    crud_js &= \"  }\\n\"\n");
        sb.append("    crud_js &= \"});\\n\"\n");
        sb.append("    crud_js &= \"document.addEventListener('submit', async function(ev) {\\n\"\n");
        sb.append("    crud_js &= \"  var form = ev.target;\\n\"\n");
        sb.append("    crud_js &= \"  if (form && form.id === 'crud_del_form' && form.dataset.delApi && form.dataset.delPanel) {\\n\"\n");
        sb.append("    crud_js &= \"    ev.preventDefault();\\n\"\n");
        sb.append("    crud_js &= \"    try {\\n\"\n");
        sb.append("    crud_js &= \"      var res = await fetch(form.dataset.delApi, { method: 'DELETE' });\\n\"\n");
        sb.append("    crud_js &= \"      if (!res.ok) { form.dataset.delApi = ''; form.submit(); return; }\\n\"\n");
        sb.append("    crud_js &= \"      if (window.vsModalClose) window.vsModalClose('mdl_crud_delete');\\n\"\n");
        sb.append("    crud_js &= \"      var ok = await crudRefreshPanel(form.dataset.delPanel);\\n\"\n");
        sb.append("    crud_js &= \"      if (!ok) { window.location.reload(); return; }\\n\"\n");
        sb.append("    crud_js &= \"      if (window.vsToast) window.vsToast('Datensatz wurde gelöscht.', 'info', 3000);\\n\"\n");
        sb.append("    crud_js &= \"    } catch (e) { form.dataset.delApi = ''; form.submit(); }\\n\"\n");
        sb.append("    crud_js &= \"    return;\\n\"\n");
        sb.append("    crud_js &= \"  }\\n\"\n");
        sb.append("    crud_js &= \"  if (form && form.hasAttribute('data-crud-ajax-form')) {\\n\"\n");
        sb.append("    crud_js &= \"    ev.preventDefault();\\n\"\n");
        sb.append("    crud_js &= \"    var apiUrl = form.getAttribute('data-api-url');\\n\"\n");
        sb.append("    crud_js &= \"    var panelId = form.getAttribute('data-refresh-panel');\\n\"\n");
        sb.append("    crud_js &= \"    var modalId = form.getAttribute('data-modal-id');\\n\"\n");
        sb.append("    crud_js &= \"    var modal = modalId ? document.getElementById(modalId) : null;\\n\"\n");
        sb.append("    crud_js &= \"    var errEl = modal ? modal.querySelector('.vs-modal-err') : null;\\n\"\n");
        sb.append("    crud_js &= \"    var recIdInput = form.querySelector('input[name=\\\"id\\\"]');\\n\"\n");
        sb.append("    crud_js &= \"    var recId = recIdInput ? parseInt(recIdInput.value || '0', 10) : 0;\\n\"\n");
        sb.append("    crud_js &= \"    var params = new URLSearchParams();\\n\"\n");
        sb.append("    crud_js &= \"    form.querySelectorAll('input[name], select[name], textarea[name]').forEach(function(inp) {\\n\"\n");
        sb.append("    crud_js &= \"      if (inp.type === 'checkbox') { params.set(inp.name, inp.checked ? '1' : '0'); }\\n\"\n");
        sb.append("    crud_js &= \"      else { params.set(inp.name, inp.value); }\\n\"\n");
        sb.append("    crud_js &= \"    });\\n\"\n");
        sb.append("    crud_js &= \"    var reqUrl = (recId > 0) ? (apiUrl + '?id=' + recId) : apiUrl;\\n\"\n");
        sb.append("    crud_js &= \"    var reqMethod = (recId > 0) ? 'PUT' : 'POST';\\n\"\n");
        sb.append("    crud_js &= \"    try {\\n\"\n");
        sb.append("    crud_js &= \"      var res = await fetch(reqUrl, { method: reqMethod, headers: { 'Content-Type': 'application/x-www-form-urlencoded; charset=utf-8' }, body: params.toString() });\\n\"\n");
        sb.append("    crud_js &= \"      var data = await res.json().catch(function(){ return { ok: res.ok }; });\\n\"\n");
        sb.append("    crud_js &= \"      if (!res.ok || data.ok === false) {\\n\"\n");
        sb.append("    crud_js &= \"        if (errEl) { errEl.textContent = data.error || 'Fehler beim Speichern.'; errEl.style.display = 'block'; }\\n\"\n");
        sb.append("    crud_js &= \"        return;\\n\"\n");
        sb.append("    crud_js &= \"      }\\n\"\n");
        sb.append("    crud_js &= \"      if (modalId && window.vsModalClose) window.vsModalClose(modalId);\\n\"\n");
        sb.append("    crud_js &= \"      var refreshed = await crudRefreshPanel(panelId);\\n\"\n");
        sb.append("    crud_js &= \"      if (!refreshed) { window.location.reload(); return; }\\n\"\n");
        sb.append("    crud_js &= \"      if (window.vsToast) window.vsToast(recId > 0 ? 'Änderungen gespeichert.' : 'Neuer Eintrag angelegt.', 'success', 3000);\\n\"\n");
        sb.append("    crud_js &= \"    } catch (e) { form.removeAttribute('data-crud-ajax-form'); form.submit(); }\\n\"\n");
        sb.append("    crud_js &= \"  }\\n\"\n");
        sb.append("    crud_js &= \"});\\n</script>\"\n\n");

        sb.append("    sequence full = render_nav(active_entity, app_title) & \"<main class=\\\"vs-crud-main\\\">\" & body_html & \"</main>\" & del_modal & crud_js\n");
        sb.append("    if length(toast_msg) > 0 then\n");
        sb.append("        full &= \"<script>window.addEventListener('DOMContentLoaded',function(){if(window.vsToast)window.vsToast(\\\"\" & esp:escape_html(toast_msg) & \"\\\",\\\"\" & esp:escape_html(toast_type) & \"\\\",3200);});</script>\"\n");
        sb.append("    end if\n");
        sb.append("    return vsui:page(page_title, full, {{\"head\", \"<link rel=\\\"stylesheet\\\" href=\\\"/css/crud-vsui.css\\\">\"}, {\"bridge\", \"0\"}})\n");
        sb.append("end function\n\n");

        // Dynamic breadcrumb trail up the entire cascading ancestry!
        sb.append("public function render_breadcrumbs(integer conn, sequence entity_name, integer rec_id, integer parent_id = 0)\n");
        sb.append("    sequence crumbs = {{\"Dashboard\", \"/\"}}\n");
        sb.append("    sequence chain = {}\n");
        sb.append("    sequence cur_ent = entity_name\n");
        sb.append("    integer cur_id = rec_id\n");
        sb.append("    integer first_parent_override = parent_id\n");
        sb.append("    for step = 1 to 10 do\n");
        sb.append("        if length(cur_ent) = 0 then exit end if\n");
        for (int i = 0; i < entities.size(); i++) {
            EntitySpec ent = entities.get(i);
            sb.append(i == 0 ? "        if " : "        elsif ")
              .append("equal(cur_ent, \"").append(ent.name).append("\") then\n");
            sb.append("            if cur_id > 0 then\n");
            String cols = ent.fkColumn != null ? (ent.displayField + ", " + ent.fkColumn) : ent.displayField;
            sb.append("                sequence r = db:query_one(conn, \"SELECT ").append(cols)
              .append(" FROM ").append(ent.name).append(" WHERE id = ?\", {cur_id})\n");
            sb.append("                if length(r) >= 1 then\n");
            sb.append("                    sequence lbl = esp:to_str(r[1])\n");
            sb.append("                    if length(lbl) = 0 then lbl = \"#\" & sprintf(\"%d\", {cur_id}) end if\n");
            sb.append("                    chain = prepend(chain, {lbl, \"/").append(ent.name).append("_form?id=\" & sprintf(\"%d\", {cur_id})})\n");
            sb.append("                    chain = prepend(chain, {\"").append(escEu(ent.title)).append("\", \"/").append(ent.name).append("\"})\n");
            if (ent.parentName != null) {
                sb.append("                    cur_ent = \"").append(ent.parentName).append("\"\n");
                sb.append("                    cur_id = to_int(r[2], 0)\n");
            } else {
                sb.append("                    cur_ent = \"\"\n");
            }
            sb.append("                else\n");
            sb.append("                    cur_ent = \"\"\n");
            sb.append("                end if\n");
            sb.append("            else\n");
            sb.append("                chain = prepend(chain, {\"Neu\", \"\"})\n");
            sb.append("                chain = prepend(chain, {\"").append(escEu(ent.title)).append("\", \"/").append(ent.name).append("\"})\n");
            if (ent.parentName != null) {
                sb.append("                if first_parent_override > 0 then\n");
                sb.append("                    cur_ent = \"").append(ent.parentName).append("\"\n");
                sb.append("                    cur_id = first_parent_override\n");
                sb.append("                    first_parent_override = 0\n");
                sb.append("                else\n");
                sb.append("                    cur_ent = \"\"\n");
                sb.append("                end if\n");
            } else {
                sb.append("                cur_ent = \"\"\n");
            }
            sb.append("            end if\n");
        }
        sb.append("        else\n");
        sb.append("            exit\n");
        sb.append("        end if\n");
        sb.append("    end for\n");
        sb.append("    crumbs &= chain\n");
        sb.append("    sequence html = \"<div class=\\\"vs-crud-breadcrumbs\\\">\"\n");
        sb.append("    for i = 1 to length(crumbs) do\n");
        sb.append("        if i > 1 then html &= \" <span class=\\\"sep\\\">›</span> \" end if\n");
        sb.append("        if length(crumbs[i][2]) > 0 and i < length(crumbs) then\n");
        sb.append("            html &= \"<a href=\\\"\" & esp:escape_html(crumbs[i][2]) & \"\\\">\" & esp:escape_html(crumbs[i][1]) & \"</a>\"\n");
        sb.append("        else\n");
        sb.append("            html &= \"<span>\" & esp:escape_html(crumbs[i][1]) & \"</span>\"\n");
        sb.append("        end if\n");
        sb.append("    end for\n");
        sb.append("    html &= \"</div>\"\n");
        sb.append("    return html\n");
        sb.append("end function\n");
        return sb.toString();
    }

    private String buildInitDbScript() {
        String driver = opts.migDriver();
        String targetExpr = opts.isEmbeddedPg() ? "crud_db:PG_DATA_DIR" : (opts.isPg() ? "crud_db:PG_CONN_STR" : "crud_db:DB_PATH");
        String shutdownLine = opts.isEmbeddedPg() ? "crud_db:shutdown_embedded_db()\n" : "";
        return "-- Initialisiert die " + (opts.isPg() ? "PostgreSQL" : "SQLite") + "-Datenbank und führt alle Schema-Migrationen aus\n"
                + "include lib/crud_db.e as crud_db\n"
                + "include std/migrate.e as mig\n\n"
                + "integer conn = crud_db:open_app_db()\n"
                + "if conn <= 0 then\n"
                + "    puts(2, \"Fehler beim Öffnen der Datenbank!\\n\")\n"
                + "    abort(1)\n"
                + "end if\n"
                + "sequence applied = mig:status(\"" + driver + "\", conn)\n"
                + "printf(1, \"[CRUD-DB] Datenbank bereit (%s): %s (%d Migration(en) aktiv)\\n\", {crud_db:DB_BACKEND, " + targetExpr + ", length(applied)})\n"
                + "crud_db:close_app_db(conn)\n"
                + shutdownLine;
    }

    private String buildHttpdJson() {
        return """
                {
                  "host": "127.0.0.1",
                  "root": "./www",
                  "http_port": 8080,
                  "https_port": 0,
                  "redirect_https": false,
                  "tls": {
                    "self_signed": false,
                    "self_signed_dir": "./.httpd_tls",
                    "reload_interval_seconds": 10
                  },
                  "index_files": ["index.esp", "index.html"],
                  "clean_esp_urls": true,
                  "gzip": true,
                  "esp": {
                    "enabled": true,
                    "dev_errors": true,
                    "cache_dir": "./.esp_cache",
                    "include_dirs": ["./lib"]
                  },
                  "access_log": true
                }
                """;
    }

    private static String colWidth(FieldSpec f) {
        if (f.isBoolean()) return "82px";
        if ("integer".equals(f.jsonType)) return "100px";
        if ("number".equals(f.jsonType)) return "125px";
        if ("date".equals(f.format)) return "115px";
        if ("email".equals(f.format)) return "210px";
        if ("textarea".equals(f.format)) return "240px";
        String ln = f.name.toLowerCase(Locale.ROOT);
        if (ln.contains("bezeichnung") || ln.contains("beschreibung") || ln.contains("name") || ln.contains("titel")) {
            return "260px";
        }
        return "155px";
    }

    private static boolean isWideField(FieldSpec f) {
        if ("textarea".equals(f.format) || "email".equals(f.format)) return true;
        String ln = f.name.toLowerCase(Locale.ROOT);
        return ln.contains("bezeichnung") || ln.contains("beschreibung") || ln.contains("bemerkung") || ln.contains("adresse") || ln.contains("notiz");
    }

    private static int findDisplayFieldIdx(EntitySpec ent, int firstFieldIdx) {
        for (int i = 0; i < ent.fields.size(); i++) {
            if (ent.fields.get(i).name.equals(ent.displayField)) {
                return firstFieldIdx + i;
            }
        }
        return 1;
    }

    private String buildDashboardEsp(String appTitle) {
        StringBuilder sb = new StringBuilder();
        sb.append("<%@ page include=\"").append(opts.dbInclude()).append(", std/vsui.e as vsui, crud_db.e as crud_db\" %>\n");
        sb.append("<%\n");
        sb.append("sequence page_html = \"\"\n");
        if (opts.authEnabled) {
            sb.append("if crud_db:require_auth(ctx, 0) then\n");
        }
        sb.append("integer conn = crud_db:open_app_db()\n");
        for (EntitySpec ent : entities) {
            sb.append("integer cnt_").append(ent.name)
              .append(" = crud_db:to_int(db:query_value(conn, \"SELECT COUNT(*) FROM ").append(ent.name).append("\", {}, 0), 0)\n");
        }
        sb.append("crud_db:close_app_db(conn)\n\n");

        sb.append("sequence body_html = \"\"\n");
        sb.append("body_html &= \"<div class=\\\"vs-crud-header\\\"><div><h1>").append(escEu(escHtml(appTitle))).append("</h1>\"\n");
        sb.append("body_html &= \"<p class=\\\"vs-crud-muted\\\">Schema-generierte kaskadierende VS-UI CRUD-Anwendung – direkter Einstieg auf jeder Ebene möglich.</p></div></div>\"\n");
        sb.append("body_html &= \"<div class=\\\"vs-crud-kpi-grid\\\">\"\n");
        for (EntitySpec ent : entities) {
            String sub = "Ebene " + (ent.depth + 1) + (ent.parentName != null
                    ? (" · Detail von " + entityByName.get(ent.parentName).title)
                    : " · Hauptentität");
            String icon = ent.depth == 0 ? "🏢" : (ent.depth == 1 ? "📄" : "📋");
            sb.append("body_html &= \"<div class=\\\"vs-crud-kpi-box\\\">\"\n");
            sb.append("body_html &= vsui:stat_card(\"kpi_").append(ent.name).append("\", \"")
              .append(escEu(ent.title)).append("\", sprintf(\"%d\", {cnt_").append(ent.name)
              .append("}), \"").append(escEu(sub)).append("\", vsui:TREND_NEUTRAL, \"")
              .append(icon).append("\", {{\"style\", \"width:100%; margin:0;\"}})\n");
            sb.append("body_html &= \"<div class=\\\"vs-crud-kpi-actions\\\">\"\n");
            sb.append("body_html &= \"<a class=\\\"vs-button vs-btn-primary\\\" href=\\\"/").append(ent.name).append("\\\">Übersicht</a>\"\n");
            sb.append("body_html &= \"<a class=\\\"vs-button vs-btn-secondary\\\" href=\\\"/").append(ent.name).append("_form\\\">+ Neu</a>\"\n");
            sb.append("body_html &= \"<a class=\\\"vs-button vs-btn-ghost\\\" href=\\\"/api_").append(ent.name).append("\\\">JSON API</a>\"\n");
            sb.append("body_html &= \"</div></div>\"\n");
        }
        sb.append("body_html &= \"</div>\"\n\n");

        sb.append("sequence tree_html = \"<ul class=\\\"vs-crud-tree\\\">\"\n");
        for (EntitySpec ent : entities) {
            sb.append("tree_html &= \"<li style=\\\"margin-left:").append(ent.depth * 24).append("px\\\">")
              .append("<a class=\\\"vs-crud-link\\\" href=\\\"/").append(ent.name).append("\\\"><strong>")
              .append(escEu(escHtml(ent.title))).append("</strong></a> ")
              .append("<span class=\\\"vs-crud-muted\\\">(Tabelle: <code>").append(ent.name).append("</code>");
            if (ent.fkColumn != null) {
                sb.append(", FK: <code>").append(ent.fkColumn).append("</code>");
            }
            sb.append(", ").append(ent.fields.size()).append(" Felder)</span></li>\"\n");
        }
        sb.append("tree_html &= \"</ul>\"\n");
        sb.append("body_html &= vsui:panel(\"pnl_schema_tree\", \"Schema-Hierarchie (Kaskadierung mit ON DELETE CASCADE)\", tree_html)\n");
        sb.append("page_html = crud_db:render_page(\"").append(escEu(appTitle)).append("\", \"dashboard\", \"")
          .append(escEu(appTitle)).append("\", body_html)\n");
        if (opts.authEnabled) {
            sb.append("end if\n");
        }
        sb.append("%><%- page_html %>");
        return sb.toString();
    }

    private String buildListEsp(EntitySpec ent, String appTitle) {
        EntitySpec parent = ent.parentName != null ? entityByName.get(ent.parentName) : null;
        StringBuilder sb = new StringBuilder();
        sb.append("<%@ page include=\"").append(opts.dbInclude()).append(", std/text.e as text, std/vsui.e as vsui, crud_db.e as crud_db\" %>\n");
        sb.append("<%\n");
        sb.append("integer redirected = 0\n");
        sb.append("sequence page_html = \"\"\n");
        if (opts.authEnabled) {
            sb.append("if not crud_db:require_auth(ctx, 0) then redirected = 1 end if\n");
        }
        sb.append("integer conn = 0\n");
        sb.append("if not redirected then conn = crud_db:open_app_db() end if\n");
        sb.append("sequence method = esp:ctx_get(ctx, \"method\", \"GET\")\n");
        sb.append("sequence q = text:trim(esp:ctx_get(ctx, \"q\", \"\"))\n");
        sb.append("integer cur_page = crud_db:to_int(esp:ctx_get(ctx, \"page\", \"1\"), 1)\n");
        sb.append("if cur_page < 1 then cur_page = 1 end if\n");
        sb.append("integer page_limit = crud_db:to_int(esp:ctx_get(ctx, \"limit\", sprintf(\"%d\", {crud_db:DEFAULT_PAGE_SIZE})), crud_db:DEFAULT_PAGE_SIZE)\n");
        sb.append("if page_limit < 1 then page_limit = crud_db:DEFAULT_PAGE_SIZE end if\n");
        sb.append("if page_limit > 500 then page_limit = 500 end if\n");
        sb.append("sequence sort_col = text:lower(text:trim(esp:ctx_get(ctx, \"sort\", \"id\")))\n");
        sb.append("sequence sort_dir = text:upper(text:trim(esp:ctx_get(ctx, \"dir\", \"DESC\")))\n");
        sb.append("if not equal(sort_dir, \"ASC\") then sort_dir = \"DESC\" end if\n");
        sb.append("sequence safe_sort = \"t.id\"\n");
        for (FieldSpec f : ent.fields) {
            sb.append("if equal(sort_col, \"").append(f.name).append("\") then safe_sort = \"t.").append(f.name).append("\" end if\n");
        }
        sb.append("integer deleted_flag = crud_db:to_int(esp:ctx_get(ctx, \"deleted\", \"0\"), 0)\n");
        if (parent != null) {
            sb.append("integer filter_parent = crud_db:to_int(esp:ctx_get(ctx, \"").append(ent.fkColumn).append("\", \"0\"), 0)\n");
        }
        // Handle POST delete directly from list
        sb.append("if not redirected and equal(method, \"POST\") and equal(esp:ctx_get(ctx, \"action\", \"\"), \"delete\") then\n");
        sb.append("    integer del_id = crud_db:to_int(esp:ctx_get(ctx, \"id\", \"0\"), 0)\n");
        sb.append("    if del_id > 0 then\n");
        sb.append("        integer dr = db:exec(conn, \"DELETE FROM ").append(ent.name).append(" WHERE id = ?\", {del_id})\n");
        sb.append("    end if\n");
        sb.append("    redirected = 1\n");
        if (parent != null) {
            sb.append("    if filter_parent > 0 then\n");
            sb.append("        esp:redirect(\"/").append(ent.name).append("?").append(ent.fkColumn).append("=\" & sprintf(\"%d\", {filter_parent}) & \"&deleted=1\", 302)\n");
            sb.append("    else\n");
            sb.append("        esp:redirect(\"/").append(ent.name).append("?deleted=1\", 302)\n");
            sb.append("    end if\n");
        } else {
            sb.append("    esp:redirect(\"/").append(ent.name).append("?deleted=1\", 302)\n");
        }
        sb.append("end if\n\n");

        // Build SELECT query with LEFT JOIN to parent + child counts
        StringBuilder selectCols = new StringBuilder("t.id");
        if (parent != null) {
            selectCols.append(", t.").append(ent.fkColumn).append(", COALESCE(p.").append(parent.displayField).append(", '')");
        }
        for (FieldSpec f : ent.fields) {
            selectCols.append(", t.").append(f.name);
        }
        for (EntitySpec ch : ent.children) {
            selectCols.append(", (SELECT COUNT(*) FROM ").append(ch.name)
                      .append(" c WHERE c.").append(ch.fkColumn).append(" = t.id)");
        }

        sb.append("sequence where_sql = \" FROM ").append(ent.name).append(" t");
        if (parent != null) {
            sb.append(" LEFT JOIN ").append(parent.name).append(" p ON p.id = t.").append(ent.fkColumn);
        }
        sb.append(" WHERE 1=1\"\n");
        sb.append("sequence params = {}\n");
        if (parent != null) {
            sb.append("if filter_parent > 0 then\n");
            sb.append("    where_sql &= \" AND t.").append(ent.fkColumn).append(" = ?\"\n");
            sb.append("    params = append(params, filter_parent)\n");
            sb.append("end if\n");
        }
        List<String> searchCols = new ArrayList<>();
        for (FieldSpec f : ent.fields) {
            if ("string".equals(f.jsonType)) searchCols.add("t." + f.name);
        }
        if (parent != null) {
            searchCols.add("COALESCE(p." + parent.displayField + ", '')");
        }
        if (!searchCols.isEmpty()) {
            sb.append("if length(q) > 0 then\n");
            sb.append("    sequence like_q = \"%\" & q & \"%\"\n");
            sb.append("    where_sql &= \" AND (");
            for (int i = 0; i < searchCols.size(); i++) {
                if (i > 0) sb.append(" OR ");
                sb.append(opts.isPg() ? ("LOWER(" + searchCols.get(i) + ") LIKE LOWER(?)") : (searchCols.get(i) + " LIKE ?"));
            }
            sb.append(")\"\n");
            for (int i = 0; i < searchCols.size(); i++) {
                sb.append("    params = append(params, like_q)\n");
            }
            sb.append("end if\n");
        }
        sb.append("sequence count_sql = \"SELECT COUNT(*)\" & where_sql\n");
        sb.append("integer offset_val = (cur_page - 1) * page_limit\n");
        sb.append("sequence sql = \"SELECT ").append(selectCols).append("\" & where_sql & \" ORDER BY \" & safe_sort & \" \" & sort_dir & sprintf(\" LIMIT %d OFFSET %d\", {page_limit, offset_val})\n");
        sb.append("integer total_rows = 0\n");
        sb.append("sequence rows = {}\n");
        if (parent != null) {
            sb.append("sequence parent_opts = {}\n");
        }
        sb.append("if not redirected then\n");
        sb.append("    total_rows = crud_db:to_int(db:query_value(conn, count_sql, params, 0), 0)\n");
        sb.append("    rows = db:query(conn, sql, params)\n");
        if (parent != null) {
            sb.append("    parent_opts = db:query(conn, \"SELECT id, ").append(parent.displayField)
              .append(" FROM ").append(parent.name).append(" ORDER BY id DESC\")\n");
        }
        sb.append("end if\n");
        sb.append("crud_db:close_app_db(conn)\n\n");
        sb.append("integer total_pages = floor((total_rows + page_limit - 1) / page_limit)\n");
        sb.append("if total_pages < 1 then total_pages = 1 end if\n\n");

        sb.append("if not redirected then\n");
        sb.append("    sequence body_html = \"\"\n");
        sb.append("    sequence new_href = \"/").append(ent.name).append("_form\"\n");
        sb.append("    sequence exp_qs = \"\"\n");
        if (parent != null) {
            sb.append("    if filter_parent > 0 then\n");
            sb.append("        new_href &= \"?").append(ent.fkColumn).append("=\" & sprintf(\"%d\", {filter_parent})\n");
            sb.append("        exp_qs &= \"&").append(ent.fkColumn).append("=\" & sprintf(\"%d\", {filter_parent})\n");
            sb.append("    end if\n");
        }
        sb.append("    body_html &= \"<div class=\\\"vs-crud-header\\\"><div><h1>").append(escEu(escHtml(ent.title))).append("</h1>\"\n");
        sb.append("    body_html &= \"<p class=\\\"vs-crud-muted\\\">\" & sprintf(\"%d\", {total_rows}) & \" Einträge gefunden");
        if (parent != null) {
            sb.append(" · Direkteinstieg inkl. Zuordnung zu <strong>").append(escEu(escHtml(parent.title))).append("</strong>");
        }
        sb.append("</p></div><div class=\\\"vs-crud-actions\\\">\"\n");
        sb.append("    body_html &= \"<a class=\\\"vs-button vs-btn-primary\\\" href=\\\"\" & new_href & \"\\\">+ Neu anlegen</a>\"\n");
        sb.append("    body_html &= \"<a class=\\\"vs-button vs-btn-ghost\\\" href=\\\"/export_").append(ent.name).append("?format=csv\" & exp_qs & \"\\\">CSV</a>\"\n");
        sb.append("    body_html &= \"<a class=\\\"vs-button vs-btn-ghost\\\" href=\\\"/export_").append(ent.name).append("?format=xlsx\" & exp_qs & \"\\\">Excel</a>\"\n");
        sb.append("    body_html &= \"<a class=\\\"vs-button vs-btn-ghost\\\" href=\\\"/export_").append(ent.name).append("?format=pdf\" & exp_qs & \"\\\">PDF</a>\"\n");
        sb.append("    body_html &= \"<a class=\\\"vs-button vs-btn-ghost\\\" href=\\\"/api_").append(ent.name).append("\\\">JSON API</a>\"\n");
        sb.append("    body_html &= \"</div></div>\"\n\n");

        // Filter Panel built with std/vsui.e
        sb.append("    sequence filter_html = \"<form class=\\\"vs-crud-toolbar\\\" method=\\\"GET\\\" action=\\\"/").append(ent.name).append("\\\">\"\n");
        sb.append("    filter_html &= vsui:input(\"fld_q\", q, {{\"name\", \"q\"}, {\"placeholder\", \"Datenbank-Suche...\"}, {\"style\", \"min-width:220px;\"}})\n");
        if (parent != null) {
            sb.append("    sequence p_combo = {{\"0\", \"Alle ").append(escEu(parent.title)).append("\"}}\n");
            sb.append("    for pi = 1 to length(parent_opts) do\n");
            sb.append("        sequence pid_s = sprintf(\"%d\", {crud_db:to_int(parent_opts[pi][1], 0)})\n");
            sb.append("        p_combo = append(p_combo, {pid_s, \"#\" & pid_s & \" – \" & esp:to_str(parent_opts[pi][2])})\n");
            sb.append("    end for\n");
            sb.append("    filter_html &= vsui:combo(\"fld_parent\", p_combo, sprintf(\"%d\", {filter_parent}), {{\"name\", \"").append(ent.fkColumn).append("\"}})\n");
        }
        sb.append("    filter_html &= vsui:button(\"btn_filter\", \"Filtern\", {{\"type\", \"submit\"}, {\"class\", \"vs-btn-secondary\"}})\n");
        sb.append("    filter_html &= \"<a class=\\\"vs-button vs-btn-ghost\\\" href=\\\"/").append(ent.name).append("\\\">Zurücksetzen</a>\"\n");
        sb.append("    filter_html &= \"</form>\"\n");
        sb.append("    body_html &= vsui:panel(\"pnl_filter_").append(ent.name).append("\", \"Suche & Filter\", filter_html)\n\n");

        // DataGrid built with vsui:grid (hydrated by html/lib2/components/vsgrid.js!)
        sb.append("    sequence grid_cols = {{\"ID\", \"68px\"}");
        if (parent != null) {
            sb.append(", {\"").append(escEu(parent.title)).append("\", \"165px\"}");
        }
        for (FieldSpec f : ent.fields) {
            sb.append(", {\"").append(escEu(f.title)).append("\", \"").append(colWidth(f)).append("\"}");
        }
        for (EntitySpec ch : ent.children) {
            sb.append(", {\"").append(escEu(ch.title)).append("\", \"140px\"}");
        }
        sb.append(", {\"Aktionen\", \"215px\"}}\n");

        sb.append("    sequence grid_rows = {}\n");
        sb.append("    for ri = 1 to length(rows) do\n");
        sb.append("        sequence r = rows[ri]\n");
        sb.append("        integer rid = crud_db:to_int(r[1], 0)\n");
        sb.append("        sequence rid_s = sprintf(\"%d\", {rid})\n");
        sb.append("        sequence grow = {\"<strong>#\" & rid_s & \"</strong>\"}\n");
        int colIdx = 2;
        if (parent != null) {
            int fkIdx = colIdx++;
            int pDispIdx = colIdx++;
            sb.append("        sequence fk_s = sprintf(\"%d\", {crud_db:to_int(r[").append(fkIdx).append("], 0)})\n");
            sb.append("        grow = append(grow, \"<a class=\\\"vs-crud-link\\\" href=\\\"/").append(parent.name)
              .append("_form?id=\" & fk_s & \"\\\">#\" & fk_s & \" \" & esp:escape_html(esp:to_str(r[").append(pDispIdx).append("])) & \"</a>\")\n");
        }
        for (FieldSpec f : ent.fields) {
            int fi = colIdx++;
            if (f.isBoolean()) {
                sb.append("        if crud_db:to_bool(r[").append(fi).append("]) then\n");
                sb.append("            grow = append(grow, \"<span class=\\\"vs-badge vs-badge-ok\\\">Ja</span>\")\n");
                sb.append("        else\n");
                sb.append("            grow = append(grow, \"<span class=\\\"vs-badge vs-badge-muted\\\">Nein</span>\")\n");
                sb.append("        end if\n");
            } else if (!f.enumValues.isEmpty() && f.isNumeric()) {
                sb.append("        grow = append(grow, \"<span class=\\\"vs-crud-num\\\">\" & sprintf(\"%g\", {crud_db:to_num(r[").append(fi).append("], 0)}) & \"</span>\")\n");
            } else if ("number".equals(f.jsonType)) {
                sb.append("        grow = append(grow, \"<span class=\\\"vs-crud-num\\\">\" & vsui:format_num_de(crud_db:to_num(r[").append(fi).append("], 0), 2) & \"</span>\")\n");
            } else if ("integer".equals(f.jsonType)) {
                sb.append("        grow = append(grow, \"<span class=\\\"vs-crud-num\\\">\" & vsui:format_num_de(crud_db:to_int(r[").append(fi).append("], 0), 0) & \"</span>\")\n");
            } else {
                sb.append("        grow = append(grow, esp:escape_html(esp:to_str(r[").append(fi).append("])))\n");
            }
        }
        for (EntitySpec ch : ent.children) {
            int ci = colIdx++;
            sb.append("        grow = append(grow, \"<a class=\\\"vs-badge vs-badge-info\\\" href=\\\"/").append(ch.name)
              .append("?").append(ch.fkColumn).append("=\" & rid_s & \"\\\">\" & sprintf(\"%d\", {crud_db:to_int(r[").append(ci).append("], 0)}) & \" ").append(escEu(escHtml(ch.title))).append("</a>\")\n");
        }
        sb.append("        sequence act_cell = \"<div class=\\\"vs-crud-row-actions\\\">\"\n");
        sb.append("        act_cell &= \"<a class=\\\"vs-button vs-btn-sm vs-btn-primary\\\" href=\\\"/").append(ent.name).append("_form?id=\" & rid_s & \"\\\">Details / Bearbeiten</a>\"\n");
        int listDispIdx = findDisplayFieldIdx(ent, parent != null ? 4 : 2);
        String listCascadeWarn = ent.children.isEmpty() ? ""
                : ("Achtung: Alle zugehörigen Detail-Einträge ("
                   + String.join(", ", ent.children.stream().map(c -> c.title).toList())
                   + ") werden durch ON DELETE CASCADE ebenfalls unwiderruflich gelöscht!");
        sb.append("        sequence row_lbl = \"").append(escEu(ent.title)).append(" #\" & rid_s\n");
        if (listDispIdx > 1) {
            sb.append("        sequence disp_v = esp:to_str(r[").append(listDispIdx).append("])\n");
            sb.append("        if length(disp_v) > 0 then row_lbl &= \" – \" & disp_v end if\n");
        }
        sb.append("        act_cell &= \"<button type=\\\"button\\\" class=\\\"vs-button vs-btn-sm vs-btn-danger\\\" data-crud-delete=\\\"1\\\" \"\n");
        sb.append("        act_cell &= \"data-del-action=\\\"/").append(ent.name).append("\\\" data-del-api=\\\"/api_").append(ent.name).append("?id=\" & rid_s & \"\\\" \"\n");
        sb.append("        act_cell &= \"data-del-panel=\\\"pnl_list_").append(ent.name).append("\\\" data-del-id=\\\"\" & rid_s & \"\\\" \"\n");
        sb.append("        act_cell &= \"data-del-label=\\\"\" & esp:escape_html(row_lbl) & \"\\\" data-del-warn=\\\"").append(escEu(escHtml(listCascadeWarn))).append("\\\"\"\n");
        if (parent != null) {
            sb.append("        act_cell &= \" data-del-fk-name=\\\"").append(ent.fkColumn).append("\\\" data-del-fk-val=\\\"\" & sprintf(\"%d\", {filter_parent}) & \"\\\"\"\n");
        }
        sb.append("        act_cell &= \">🗑 Löschen</button></div>\"\n");
        sb.append("        grow = append(grow, act_cell)\n");
        sb.append("        grid_rows = append(grid_rows, grow)\n");
        sb.append("    end for\n");

        sb.append("    sequence list_cnt = vsui:grid(\"grd_").append(ent.name).append("\", grid_cols, grid_rows)\n");
        sb.append("    if length(rows) = 0 then\n");
        sb.append("        list_cnt &= \"<p class=\\\"vs-crud-muted\\\" style=\\\"margin:8px 0 0;\\\">Noch keine Einträge vorhanden.</p>\"\n");
        sb.append("    end if\n");
        sb.append("    if total_pages > 1 then\n");
        sb.append("        list_cnt &= \"<div style=\\\"display:flex;align-items:center;justify-content:space-between;margin-top:12px;gap:8px;\\\">\"\n");
        sb.append("        list_cnt &= sprintf(\"<span class=\\\"vs-crud-muted\\\">Seite %d von %d (%d Einträge)</span><div>\", {cur_page, total_pages, total_rows})\n");
        sb.append("        if cur_page > 1 then\n");
        sb.append("            list_cnt &= sprintf(\"<a class=\\\"vs-button vs-btn-sm vs-btn-secondary\\\" href=\\\"/").append(ent.name).append("?page=%d&limit=%d&sort=%s&dir=%s\\\">← Zurück</a> \", {cur_page - 1, page_limit, sort_col, sort_dir})\n");
        sb.append("        end if\n");
        sb.append("        if cur_page < total_pages then\n");
        sb.append("            list_cnt &= sprintf(\"<a class=\\\"vs-button vs-btn-sm vs-btn-secondary\\\" href=\\\"/").append(ent.name).append("?page=%d&limit=%d&sort=%s&dir=%s\\\">Weiter →</a>\", {cur_page + 1, page_limit, sort_col, sort_dir})\n");
        sb.append("        end if\n");
        sb.append("        list_cnt &= \"</div></div>\"\n");
        sb.append("    end if\n");
        sb.append("    body_html &= vsui:panel(\"pnl_list_").append(ent.name).append("\", \"").append(escEu(ent.title))
          .append(" (\" & sprintf(\"%d\", {total_rows}) & \" Einträge)\", list_cnt)\n");
        sb.append("    sequence toast_m = \"\"\n");
        sb.append("    if deleted_flag > 0 then toast_m = \"Datensatz wurde gelöscht.\" end if\n");
        sb.append("    page_html = crud_db:render_page(\"").append(escEu(ent.title)).append(" – ").append(escEu(appTitle))
          .append("\", \"").append(ent.name).append("\", \"").append(escEu(appTitle)).append("\", body_html, toast_m, \"info\")\n");
        sb.append("end if\n");
        sb.append("%><%- page_html %>");
        return sb.toString();
    }

    private String buildFormEsp(EntitySpec ent, String appTitle) {
        EntitySpec parent = ent.parentName != null ? entityByName.get(ent.parentName) : null;
        StringBuilder sb = new StringBuilder();
        sb.append("<%@ page include=\"").append(opts.dbInclude()).append(", std/text.e as text, std/vsui.e as vsui, crud_db.e as crud_db\" %>\n");
        sb.append("<%\n");
        sb.append("integer redirected = 0\n");
        if (opts.authEnabled) {
            sb.append("if not crud_db:require_auth(ctx, 0) then redirected = 1 end if\n");
        }
        sb.append("integer conn = 0\n");
        sb.append("if not redirected then conn = crud_db:open_app_db() end if\n");
        sb.append("sequence method = esp:ctx_get(ctx, \"method\", \"GET\")\n");
        sb.append("integer rec_id = crud_db:to_int(esp:ctx_get(ctx, \"id\", \"0\"), 0)\n");
        sb.append("sequence return_to = text:trim(esp:ctx_get(ctx, \"return_to\", \"\"))\n");
        sb.append("sequence err_msg = \"\"\n");
        sb.append("integer saved_flag = crud_db:to_int(esp:ctx_get(ctx, \"saved\", \"0\"), 0)\n\n");

        if (parent != null) {
            sb.append("integer f_").append(ent.fkColumn)
              .append(" = crud_db:to_int(esp:ctx_get(ctx, \"").append(ent.fkColumn).append("\", \"0\"), 0)\n");
        }
        for (FieldSpec f : ent.fields) {
            if (f.isBoolean()) {
                sb.append("integer f_").append(f.name).append(" = ").append(f.sqlDefault()).append("\n");
            } else if ("integer".equals(f.jsonType)) {
                sb.append("integer f_").append(f.name).append(" = ").append(f.sqlDefault()).append("\n");
            } else if ("number".equals(f.jsonType)) {
                sb.append("atom f_").append(f.name).append(" = ").append(f.sqlDefault()).append("\n");
            } else {
                sb.append("sequence f_").append(f.name).append(" = \"").append(escEu(f.defaultVal)).append("\"\n");
            }
        }
        sb.append("\n");

        // POST handling (save or delete with PRG redirect!)
        sb.append("if not redirected and equal(method, \"POST\") then\n");
        sb.append("    sequence act = esp:ctx_get(ctx, \"action\", \"save\")\n");
        sb.append("    if equal(act, \"delete\") and rec_id > 0 then\n");
        sb.append("        integer dr = db:exec(conn, \"DELETE FROM ").append(ent.name).append(" WHERE id = ?\", {rec_id})\n");
        sb.append("        redirected = 1\n");
        sb.append("        if length(return_to) > 0 then\n");
        sb.append("            esp:redirect(return_to, 302)\n");
        sb.append("        else\n");
        sb.append("            esp:redirect(\"/").append(ent.name).append("?deleted=1\", 302)\n");
        sb.append("        end if\n");
        sb.append("    else\n");
        if (parent != null) {
            sb.append("        f_").append(ent.fkColumn)
              .append(" = crud_db:to_int(esp:ctx_get(ctx, \"").append(ent.fkColumn).append("\", \"0\"), 0)\n");
            sb.append("        if f_").append(ent.fkColumn).append(" <= 0 then\n");
            sb.append("            err_msg &= \"Bitte übergeordneten Eintrag (").append(escEu(parent.title)).append(") auswählen. \"\n");
            sb.append("        end if\n");
        }
        for (FieldSpec f : ent.fields) {
            if (f.isBoolean()) {
                sb.append("        f_").append(f.name).append(" = crud_db:to_bool(esp:ctx_get(ctx, \"").append(f.name).append("\", \"0\"))\n");
            } else if ("integer".equals(f.jsonType)) {
                sb.append("        f_").append(f.name).append(" = crud_db:to_int(esp:ctx_get(ctx, \"").append(f.name).append("\", \"").append(f.sqlDefault()).append("\"), ").append(f.sqlDefault()).append(")\n");
            } else if ("number".equals(f.jsonType)) {
                sb.append("        f_").append(f.name).append(" = crud_db:to_num(esp:ctx_get(ctx, \"").append(f.name).append("\", \"").append(f.sqlDefault()).append("\"), ").append(f.sqlDefault()).append(")\n");
            } else {
                sb.append("        f_").append(f.name).append(" = text:trim(esp:ctx_get(ctx, \"").append(f.name).append("\", \"\"))\n");
                if (f.required) {
                    sb.append("        if length(f_").append(f.name).append(") = 0 then\n");
                    sb.append("            err_msg &= \"Pflichtfeld '").append(escEu(f.title)).append("' fehlt. \"\n");
                    sb.append("        end if\n");
                }
            }
        }

        sb.append("        if length(err_msg) = 0 then\n");
        List<String> allCols = new ArrayList<>();
        if (parent != null) allCols.add(ent.fkColumn);
        for (FieldSpec f : ent.fields) allCols.add(f.name);

        String colList = String.join(", ", allCols);
        String placeholders = String.join(", ", allCols.stream().map(c -> "?").toList());
        String setClauses = String.join(", ", allCols.stream().map(c -> c + " = ?").toList());
        String valVars = String.join(", ", allCols.stream().map(c -> "f_" + c).toList());

        sb.append("            if rec_id > 0 then\n");
        sb.append("                integer ur = db:exec(conn, \"UPDATE ").append(ent.name).append(" SET ")
          .append(setClauses).append(" WHERE id = ?\", {").append(valVars).append(", rec_id})\n");
        sb.append("                if ur <= 0 then err_msg = \"Speicherfehler: \" & db:errmsg(conn) end if\n");
            sb.append("            else\n");
            if (opts.isPg()) {
                sb.append("                object nid_val = db:query_value(conn, \"INSERT INTO ").append(ent.name).append(" (")
                  .append(colList).append(") VALUES (").append(placeholders).append(") RETURNING id\", {").append(valVars).append("}, 0)\n");
                sb.append("                rec_id = crud_db:to_int(nid_val, 0)\n");
                sb.append("                if rec_id <= 0 then\n");
                sb.append("                    err_msg = \"Anlagefehler: \" & db:errmsg(conn)\n");
                sb.append("                end if\n");
            } else {
                sb.append("                integer ir = db:exec(conn, \"INSERT INTO ").append(ent.name).append(" (")
                  .append(colList).append(") VALUES (").append(placeholders).append(")\", {").append(valVars).append("})\n");
                sb.append("                if ir <= 0 then\n");
                sb.append("                    err_msg = \"Anlagefehler: \" & db:errmsg(conn)\n");
                sb.append("                else\n");
                sb.append("                    rec_id = db:last_insert_id(conn)\n");
                sb.append("                end if\n");
            }
            sb.append("            end if\n");
        sb.append("            if length(err_msg) = 0 then\n");
        sb.append("                redirected = 1\n");
        sb.append("                if length(return_to) > 0 then\n");
        sb.append("                    esp:redirect(return_to, 302)\n");
        sb.append("                else\n");
        sb.append("                    esp:redirect(\"/").append(ent.name).append("_form?id=\" & sprintf(\"%d\", {rec_id}) & \"&saved=1\", 302)\n");
        sb.append("                end if\n");
        sb.append("            end if\n");
        sb.append("        end if\n");
        sb.append("    end if\n");
        sb.append("elsif not redirected and rec_id > 0 then\n");
        sb.append("    sequence row = db:query_one(conn, \"SELECT ").append(colList)
          .append(" FROM ").append(ent.name).append(" WHERE id = ?\", {rec_id})\n");
        sb.append("    if length(row) >= ").append(allCols.size()).append(" then\n");
        int idx = 1;
        if (parent != null) {
            sb.append("        f_").append(ent.fkColumn).append(" = crud_db:to_int(row[").append(idx++).append("], 0)\n");
        }
        for (FieldSpec f : ent.fields) {
            if (f.isBoolean()) {
                sb.append("        f_").append(f.name).append(" = crud_db:to_bool(row[").append(idx++).append("])\n");
            } else if ("integer".equals(f.jsonType)) {
                sb.append("        f_").append(f.name).append(" = crud_db:to_int(row[").append(idx++).append("], 0)\n");
            } else if ("number".equals(f.jsonType)) {
                sb.append("        f_").append(f.name).append(" = crud_db:to_num(row[").append(idx++).append("], 0.0)\n");
            } else {
                sb.append("        f_").append(f.name).append(" = esp:to_str(row[").append(idx++).append("])\n");
            }
        }
        sb.append("    end if\n");
        sb.append("end if\n\n");

        if (parent != null) {
            sb.append("sequence parent_opts = {}\n");
        }
        for (EntitySpec ch : ent.children) {
            sb.append("sequence children_").append(ch.name).append(" = {}\n");
        }
        sb.append("sequence bc_html = \"\"\n");
        sb.append("if not redirected then\n");
        if (parent != null) {
            sb.append("    parent_opts = db:query(conn, \"SELECT id, ").append(parent.displayField)
              .append(" FROM ").append(parent.name).append(" ORDER BY id DESC\")\n");
        }
        for (EntitySpec ch : ent.children) {
            StringBuilder chCols = new StringBuilder("c.id");
            for (FieldSpec cf : ch.fields) chCols.append(", c.").append(cf.name);
            for (EntitySpec gc : ch.children) {
                chCols.append(", (SELECT COUNT(*) FROM ").append(gc.name)
                      .append(" g WHERE g.").append(gc.fkColumn).append(" = c.id)");
            }
            sb.append("    if rec_id > 0 then\n");
            sb.append("        children_").append(ch.name)
              .append(" = db:query(conn, \"SELECT ").append(chCols)
              .append(" FROM ").append(ch.name).append(" c WHERE c.").append(ch.fkColumn)
              .append(" = ? ORDER BY c.id ASC\", {rec_id})\n");
            sb.append("    end if\n");
        }
        sb.append("    bc_html = crud_db:render_breadcrumbs(conn, \"").append(ent.name)
          .append("\", rec_id, ").append(parent != null ? ("f_" + ent.fkColumn) : "0").append(")\n");
        sb.append("end if\n");
        sb.append("crud_db:close_app_db(conn)\n\n");

        // Build VS-UI Form & Cascading Detail Panels
        sb.append("sequence page_html = \"\"\n");
        sb.append("if not redirected then\n");
        sb.append("    sequence rec_id_s = sprintf(\"%d\", {rec_id})\n");
        sb.append("    sequence form_title = \"Neuer Eintrag: ").append(escEu(ent.title)).append("\"\n");
        sb.append("    if rec_id > 0 then form_title = \"").append(escEu(ent.title)).append(" #\" & rec_id_s & \" bearbeiten\" end if\n");
        sb.append("    sequence body_html = bc_html\n");
        sb.append("    body_html &= \"<div class=\\\"vs-crud-header\\\"><h1>\" & esp:escape_html(form_title) & \"</h1><div class=\\\"vs-crud-actions\\\">\"\n");
        sb.append("    body_html &= \"<a class=\\\"vs-button vs-btn-ghost\\\" href=\\\"/").append(ent.name).append("\\\">Zur Übersicht</a>\"\n");
        if (parent != null) {
            sb.append("    if f_").append(ent.fkColumn).append(" > 0 then\n");
            sb.append("        sequence p_id_s = sprintf(\"%d\", {f_").append(ent.fkColumn).append("})\n");
            sb.append("        body_html &= \"<a class=\\\"vs-button vs-btn-secondary\\\" href=\\\"/").append(parent.name)
              .append("_form?id=\" & p_id_s & \"\\\">Zu ").append(escEu(escHtml(parent.title))).append(" #\" & p_id_s & \"</a>\"\n");
            sb.append("    end if\n");
        }
        sb.append("    body_html &= \"</div></div>\"\n");
        sb.append("    if saved_flag > 0 then body_html &= \"<div class=\\\"vs-alert vs-alert-ok\\\">Datensatz erfolgreich gespeichert.</div>\" end if\n");
        sb.append("    if length(err_msg) > 0 then body_html &= \"<div class=\\\"vs-alert vs-alert-err\\\">\" & esp:escape_html(err_msg) & \"</div>\" end if\n\n");

        sb.append("    sequence fhtml = \"<form method=\\\"POST\\\" action=\\\"/").append(ent.name).append("_form\\\" class=\\\"vs-crud-form-grid\\\">\"\n");
        sb.append("    fhtml &= \"<input type=\\\"hidden\\\" name=\\\"action\\\" value=\\\"save\\\">\"\n");
        sb.append("    fhtml &= \"<input type=\\\"hidden\\\" name=\\\"id\\\" value=\\\"\" & rec_id_s & \"\\\">\"\n");
        sb.append("    fhtml &= \"<input type=\\\"hidden\\\" name=\\\"return_to\\\" value=\\\"\" & esp:escape_html(return_to) & \"\\\">\"\n");

        if (parent != null) {
            sb.append("    sequence p_combo = {{\"\", \"-- Bitte ").append(escEu(parent.title)).append(" wählen --\"}}\n");
            sb.append("    for pi = 1 to length(parent_opts) do\n");
            sb.append("        sequence pid_s = sprintf(\"%d\", {crud_db:to_int(parent_opts[pi][1], 0)})\n");
            sb.append("        p_combo = append(p_combo, {pid_s, \"#\" & pid_s & \" – \" & esp:to_str(parent_opts[pi][2])})\n");
            sb.append("    end for\n");
            sb.append("    sequence fk_sel = \"\"\n");
            sb.append("    if f_").append(ent.fkColumn).append(" > 0 then fk_sel = sprintf(\"%d\", {f_").append(ent.fkColumn).append("}) end if\n");
            sb.append("    fhtml &= \"<div class=\\\"vs-crud-field\\\">\" & vsui:ui_label(\"").append(escEu(parent.title)).append(" *\", \"fld_").append(ent.fkColumn).append("\") & ")
              .append("vsui:combo(\"fld_").append(ent.fkColumn).append("\", p_combo, fk_sel, {{\"name\", \"").append(ent.fkColumn).append("\"}, {\"required\", \"1\"}}) & \"</div>\"\n");
        }

        for (FieldSpec f : ent.fields) {
            String lbl = escEu(f.title + (f.required ? " *" : ""));
            String reqOpt = f.required ? ", {\"required\", \"1\"}" : "";
            sb.append("    fhtml &= \"<div class=\\\"vs-crud-field\\\">\" & vsui:ui_label(\"").append(lbl).append("\", \"fld_").append(f.name).append("\") & ");
            if (!f.enumValues.isEmpty()) {
                StringBuilder evArr = new StringBuilder("{");
                for (int ei = 0; ei < f.enumValues.size(); ei++) {
                    if (ei > 0) evArr.append(", ");
                    String ev = escEu(f.enumValues.get(ei));
                    evArr.append("{\"").append(ev).append("\", \"").append(ev).append("\"}");
                }
                evArr.append("}");
                String selExpr = f.isNumeric() ? ("sprintf(\"%g\", {f_" + f.name + "})") : ("f_" + f.name);
                sb.append("vsui:combo(\"fld_").append(f.name).append("\", ").append(evArr).append(", ").append(selExpr)
                  .append(", {{\"name\", \"").append(f.name).append("\"}").append(reqOpt).append("})");
            } else if (f.isBoolean()) {
                sb.append("vsui:check(\"fld_").append(f.name).append("\", \"Aktiviert\", f_").append(f.name)
                  .append(", {{\"name\", \"").append(f.name).append("\"}, {\"value\", \"1\"}})");
            } else if ("textarea".equals(f.format)) {
                sb.append("vsui:textarea(\"fld_").append(f.name).append("\", f_").append(f.name)
                  .append(", 3, {{\"name\", \"").append(f.name).append("\"}").append(reqOpt).append("})");
            } else if ("number".equals(f.jsonType)) {
                sb.append("vsui:numinput(\"fld_").append(f.name).append("\", f_").append(f.name)
                  .append(", 2, {{\"name\", \"").append(f.name).append("\"}").append(reqOpt).append("})");
            } else if ("integer".equals(f.jsonType)) {
                sb.append("vsui:numinput(\"fld_").append(f.name).append("\", f_").append(f.name)
                  .append(", 0, {{\"name\", \"").append(f.name).append("\"}").append(reqOpt).append("})");
            } else if ("date".equals(f.format)) {
                sb.append("vsui:dateinput(\"fld_").append(f.name).append("\", f_").append(f.name)
                  .append(", {{\"name\", \"").append(f.name).append("\"}").append(reqOpt).append("})");
            } else {
                String inpType = "email".equals(f.format) ? "email" : ("date-time".equals(f.format) ? "datetime-local" : "text");
                sb.append("vsui:input(\"fld_").append(f.name).append("\", f_").append(f.name)
                  .append(", {{\"name\", \"").append(f.name).append("\"}, {\"type\", \"").append(inpType).append("\"}").append(reqOpt).append("})");
            }
            sb.append(" & \"</div>\"\n");
        }

        sb.append("    fhtml &= \"<div class=\\\"vs-crud-form-actions\\\">\" & vsui:button(\"btn_save_").append(ent.name)
          .append("\", \"Speichern\", {{\"type\", \"submit\"}, {\"class\", \"vs-btn-primary\"}}) & \"</div></form>\"\n");

        sb.append("    if rec_id > 0 then\n");
        String delLabel = "🗑 Eintrag löschen" + (!ent.children.isEmpty() ? " (inkl. Detail-Einträge)" : "");
        String formCascadeWarn = ent.children.isEmpty() ? ""
                : ("Achtung: Alle zugehörigen Detail-Einträge ("
                   + String.join(", ", ent.children.stream().map(c -> c.title).toList())
                   + ") werden durch ON DELETE CASCADE ebenfalls unwiderruflich gelöscht!");
        sb.append("        sequence cur_lbl = \"").append(escEu(ent.title)).append(" #\" & rec_id_s\n");
        if (!"id".equals(ent.displayField)) {
            sb.append("        sequence cur_disp = esp:to_str(f_").append(ent.displayField).append(")\n");
            sb.append("        if length(cur_disp) > 0 then cur_lbl &= \" – \" & cur_disp end if\n");
        }
        sb.append("        fhtml &= \"<div class=\\\"vs-crud-delete-bar\\\">\"\n");
        sb.append("        fhtml &= \"<button type=\\\"button\\\" id=\\\"btn_del_").append(ent.name).append("\\\" class=\\\"vs-button vs-btn-danger\\\" data-crud-delete=\\\"1\\\" \"\n");
        sb.append("        fhtml &= \"data-del-action=\\\"/").append(ent.name).append("_form\\\" data-del-id=\\\"\" & rec_id_s & \"\\\" \"\n");
        sb.append("        fhtml &= \"data-del-label=\\\"\" & esp:escape_html(cur_lbl) & \"\\\" data-del-warn=\\\"").append(escEu(escHtml(formCascadeWarn))).append("\\\" \"\n");
        sb.append("        fhtml &= \"data-del-return=\\\"\" & esp:escape_html(return_to) & \"\\\">").append(escEu(delLabel)).append("</button></div>\"\n");
        sb.append("    end if\n");
        sb.append("    body_html &= vsui:panel(\"pnl_form_").append(ent.name).append("\", form_title, fhtml)\n\n");

        // Cascading Detail Sub-Tables & Spacious VS-UI AJAX Create/Edit Modals for EVERY Child Entity!
        if (!ent.children.isEmpty()) {
            sb.append("    if rec_id > 0 then\n");
            for (EntitySpec ch : ent.children) {
                boolean chIsLeaf = ch.children.isEmpty();
                String chCascadeWarn = chIsLeaf ? ""
                        : ("Achtung: Alle zugehörigen Unter-Einträge ("
                           + String.join(", ", ch.children.stream().map(gc -> gc.title).toList())
                           + ") werden durch ON DELETE CASCADE ebenfalls gelöscht!");
                sb.append("        sequence det_").append(ch.name).append(" = \"<div class=\\\"vs-crud-section-head\\\">\"\n");
                sb.append("        det_").append(ch.name).append(" &= \"<div class=\\\"vs-crud-detail-meta\\\"><span class=\\\"vs-badge vs-badge-info\\\">\" & sprintf(\"%d\", {length(children_").append(ch.name).append(")}) & \" Einträge</span>\"\n");
                sb.append("        det_").append(ch.name).append(" &= \"<span class=\\\"vs-crud-muted\\\">Subschema von ")
                  .append(escEu(escHtml(ent.title))).append(" #\" & rec_id_s & \"</span></div><div class=\\\"vs-crud-actions\\\">\"\n");
                sb.append("        det_").append(ch.name).append(" &= \"<button type=\\\"button\\\" class=\\\"vs-button vs-btn-primary\\\" data-crud-modal-new=\\\"mdl_child_").append(ch.name)
                  .append("\\\" data-modal-title=\\\"Neuer Eintrag: ").append(escEu(escHtml(ch.title))).append("\\\">+ ").append(escEu(escHtml(ch.title))).append(" hinzufügen</button>\"\n");
                if (!chIsLeaf) {
                    sb.append("        det_").append(ch.name).append(" &= \"<a class=\\\"vs-button vs-btn-secondary\\\" href=\\\"/").append(ch.name)
                      .append("_form?").append(ch.fkColumn).append("=\" & rec_id_s & \"&return_to=/").append(ent.name).append("_form%3Fid%3D\" & rec_id_s & \"\\\">+ Vollbild-Formular</a>\"\n");
                }
                sb.append("        det_").append(ch.name).append(" &= \"<a class=\\\"vs-button vs-btn-ghost\\\" href=\\\"/").append(ch.name)
                  .append("?").append(ch.fkColumn).append("=\" & rec_id_s & \"\\\">Alle in Liste</a></div></div>\"\n");

                sb.append("        sequence cols_").append(ch.name).append(" = {{\"ID\", \"60px\"}");
                for (FieldSpec cf : ch.fields) {
                    sb.append(", {\"").append(escEu(cf.title)).append("\", \"").append(colWidth(cf)).append("\"}");
                }
                for (EntitySpec gc : ch.children) {
                    sb.append(", {\"").append(escEu(gc.title)).append("\", \"145px\"}");
                }
                sb.append(", {\"Aktionen\", \"205px\"}}\n");

                int chDispIdx = findDisplayFieldIdx(ch, 2);
                sb.append("        sequence drows_").append(ch.name).append(" = {}\n");
                sb.append("        for ci = 1 to length(children_").append(ch.name).append(") do\n");
                sb.append("            sequence cr = children_").append(ch.name).append("[ci]\n");
                sb.append("            integer cid = crud_db:to_int(cr[1], 0)\n");
                sb.append("            sequence cid_s = sprintf(\"%d\", {cid})\n");
                sb.append("            sequence drow = {\"<strong>#\" & cid_s & \"</strong>\"}\n");
                sb.append("            sequence edit_attrs = \"\"\n");
                int cIdx = 2;
                for (FieldSpec cf : ch.fields) {
                    int fi = cIdx++;
                    if (cf.isBoolean()) {
                        sb.append("            integer b_v = crud_db:to_bool(cr[").append(fi).append("])\n");
                        sb.append("            if b_v then drow = append(drow, \"<span class=\\\"vs-badge vs-badge-ok\\\">Ja</span>\") else drow = append(drow, \"<span class=\\\"vs-badge vs-badge-muted\\\">Nein</span>\") end if\n");
                        sb.append("            edit_attrs &= \" data-f-").append(cf.name).append("=\\\"\" & sprintf(\"%d\", {b_v}) & \"\\\"\"\n");
                    } else if (!cf.enumValues.isEmpty() && cf.isNumeric()) {
                        sb.append("            sequence e_v = sprintf(\"%g\", {crud_db:to_num(cr[").append(fi).append("], 0)})\n");
                        sb.append("            drow = append(drow, \"<span class=\\\"vs-crud-num\\\">\" & esp:escape_html(e_v) & \"</span>\")\n");
                        sb.append("            edit_attrs &= \" data-f-").append(cf.name).append("=\\\"\" & esp:escape_html(e_v) & \"\\\"\"\n");
                    } else if ("number".equals(cf.jsonType)) {
                        sb.append("            sequence n_v = vsui:format_num_de(crud_db:to_num(cr[").append(fi).append("], 0), 2)\n");
                        sb.append("            drow = append(drow, \"<span class=\\\"vs-crud-num\\\">\" & n_v & \"</span>\")\n");
                        sb.append("            edit_attrs &= \" data-f-").append(cf.name).append("=\\\"\" & esp:escape_html(n_v) & \"\\\"\"\n");
                    } else if ("integer".equals(cf.jsonType)) {
                        sb.append("            sequence i_v = vsui:format_num_de(crud_db:to_int(cr[").append(fi).append("], 0), 0)\n");
                        sb.append("            drow = append(drow, \"<span class=\\\"vs-crud-num\\\">\" & i_v & \"</span>\")\n");
                        sb.append("            edit_attrs &= \" data-f-").append(cf.name).append("=\\\"\" & esp:escape_html(i_v) & \"\\\"\"\n");
                    } else {
                        sb.append("            sequence s_v = esp:to_str(cr[").append(fi).append("])\n");
                        sb.append("            drow = append(drow, esp:escape_html(s_v))\n");
                        sb.append("            edit_attrs &= \" data-f-").append(cf.name).append("=\\\"\" & esp:escape_html(s_v) & \"\\\"\"\n");
                    }
                }
                for (EntitySpec gc : ch.children) {
                    int gi = cIdx++;
                    sb.append("            drow = append(drow, \"<a class=\\\"vs-badge vs-badge-info\\\" href=\\\"/").append(ch.name)
                      .append("_form?id=\" & cid_s & \"\\\">\" & sprintf(\"%d\", {crud_db:to_int(cr[").append(gi).append("], 0)}) & \" ").append(escEu(escHtml(gc.title))).append("</a>\")\n");
                }
                sb.append("            sequence ch_lbl = \"").append(escEu(ch.title)).append(" #\" & cid_s\n");
                if (chDispIdx > 1) {
                    sb.append("            sequence cd_v = esp:to_str(cr[").append(chDispIdx).append("])\n");
                    sb.append("            if length(cd_v) > 0 then ch_lbl &= \" – \" & cd_v end if\n");
                }
                sb.append("            sequence dact = \"<div class=\\\"vs-crud-row-actions\\\">\"\n");
                if (chIsLeaf) {
                    sb.append("            dact &= \"<button type=\\\"button\\\" class=\\\"vs-button vs-btn-sm vs-btn-primary\\\" data-crud-modal-edit=\\\"mdl_child_").append(ch.name)
                      .append("\\\" data-modal-title=\\\"\" & esp:escape_html(\"").append(escEu(ch.title)).append(" #\" & cid_s & \" bearbeiten\") & \"\\\" data-row-id=\\\"\" & cid_s & \"\\\"\" & edit_attrs & \">✎ Bearbeiten</button>\"\n");
                } else {
                    sb.append("            dact &= \"<a class=\\\"vs-button vs-btn-sm vs-btn-primary\\\" href=\\\"/").append(ch.name).append("_form?id=\" & cid_s & \"\\\">Details öffnen</a>\"\n");
                }
                sb.append("            dact &= \"<button type=\\\"button\\\" class=\\\"vs-button vs-btn-sm vs-btn-danger\\\" data-crud-delete=\\\"1\\\" \"\n");
                sb.append("            dact &= \"data-del-action=\\\"/").append(ch.name).append("_form\\\" data-del-api=\\\"/api_").append(ch.name).append("?id=\" & cid_s & \"\\\" \"\n");
                sb.append("            dact &= \"data-del-panel=\\\"pnl_det_").append(ch.name).append("\\\" data-del-id=\\\"\" & cid_s & \"\\\" \"\n");
                sb.append("            dact &= \"data-del-label=\\\"\" & esp:escape_html(ch_lbl) & \"\\\" data-del-warn=\\\"").append(escEu(escHtml(chCascadeWarn))).append("\\\" \"\n");
                sb.append("            dact &= \"data-del-return=\\\"/").append(ent.name).append("_form?id=\" & rec_id_s & \"\\\">🗑 Löschen</button></div>\"\n");
                sb.append("            drow = append(drow, dact)\n");
                sb.append("            drows_").append(ch.name).append(" = append(drows_").append(ch.name).append(", drow)\n");
                sb.append("        end for\n");

                sb.append("        if length(children_").append(ch.name).append(") = 0 then\n");
                sb.append("            det_").append(ch.name).append(" &= \"<div class=\\\"vs-crud-empty\\\">Noch keine ").append(escEu(escHtml(ch.title)))
                  .append(" vorhanden. Klicken Sie oben auf <strong>+ ").append(escEu(escHtml(ch.title))).append(" hinzufügen</strong>.</div>\"\n");
                sb.append("        else\n");
                sb.append("            det_").append(ch.name).append(" &= vsui:grid(\"grd_det_").append(ch.name).append("\", cols_").append(ch.name).append(", drows_").append(ch.name).append(")\n");
                sb.append("        end if\n");

                sb.append("        body_html &= vsui:panel(\"pnl_det_").append(ch.name).append("\", \"Detail: ").append(escEu(ch.title))
                  .append(" (\" & sprintf(\"%d\", {length(children_").append(ch.name).append(")}) & \")\", det_").append(ch.name).append(")\n");

                // Spacious VS-UI Modal Dialog for Create & Edit (saves via ESP AJAX!)
                sb.append("        sequence mf_").append(ch.name).append(" = \"<div class=\\\"vs-alert vs-alert-err vs-modal-err\\\" style=\\\"display:none;\\\"></div>\"\n");
                sb.append("        mf_").append(ch.name).append(" &= \"<form id=\\\"frm_child_").append(ch.name).append("\\\" method=\\\"POST\\\" action=\\\"/").append(ch.name)
                  .append("_form\\\" class=\\\"vs-crud-modal-grid\\\" data-crud-ajax-form=\\\"1\\\" data-api-url=\\\"/api_").append(ch.name)
                  .append("\\\" data-refresh-panel=\\\"pnl_det_").append(ch.name).append("\\\" data-modal-id=\\\"mdl_child_").append(ch.name).append("\\\">\"\n");
                sb.append("        mf_").append(ch.name).append(" &= \"<input type=\\\"hidden\\\" name=\\\"action\\\" value=\\\"save\\\">\"\n");
                sb.append("        mf_").append(ch.name).append(" &= \"<input type=\\\"hidden\\\" name=\\\"id\\\" value=\\\"0\\\">\"\n");
                sb.append("        mf_").append(ch.name).append(" &= \"<input type=\\\"hidden\\\" name=\\\"").append(ch.fkColumn).append("\\\" value=\\\"\" & rec_id_s & \"\\\">\"\n");
                sb.append("        mf_").append(ch.name).append(" &= \"<input type=\\\"hidden\\\" name=\\\"return_to\\\" value=\\\"/").append(ent.name).append("_form?id=\" & rec_id_s & \"&saved=1\\\">\"\n");
                for (FieldSpec cf : ch.fields) {
                    String qid = "mdl_" + ch.name + "_" + cf.name;
                    String fldCls = isWideField(cf) ? "vs-crud-field vs-crud-field-wide" : "vs-crud-field";
                    String lbl = escEu(cf.title + (cf.required ? " *" : ""));
                    String reqOpt = cf.required ? ", {\"required\", \"1\"}" : "";
                    sb.append("        mf_").append(ch.name).append(" &= \"<div class=\\\"").append(fldCls).append("\\\">\" & vsui:ui_label(\"").append(lbl).append("\", \"").append(qid).append("\") & ");
                    if (!cf.enumValues.isEmpty()) {
                        StringBuilder evArr = new StringBuilder("{");
                        for (int ei = 0; ei < cf.enumValues.size(); ei++) {
                            if (ei > 0) evArr.append(", ");
                            String ev = escEu(cf.enumValues.get(ei));
                            evArr.append("{\"").append(ev).append("\", \"").append(ev).append("\"}");
                        }
                        evArr.append("}");
                        String defSel = cf.defaultVal.isEmpty() ? cf.enumValues.get(0) : cf.defaultVal;
                        sb.append("vsui:combo(\"").append(qid).append("\", ").append(evArr)
                          .append(", \"").append(escEu(defSel)).append("\", {{\"name\", \"").append(cf.name).append("\"}, {\"title\", \"").append(escEu(cf.title)).append("\"}").append(reqOpt).append("})");
                    } else if (cf.isBoolean()) {
                        sb.append("vsui:check(\"").append(qid).append("\", \"Aktiviert\", 1, {{\"name\", \"").append(cf.name).append("\"}, {\"value\", \"1\"}})");
                    } else if ("textarea".equals(cf.format)) {
                        sb.append("vsui:textarea(\"").append(qid).append("\", \"").append(escEu(cf.defaultVal))
                          .append("\", 3, {{\"name\", \"").append(cf.name).append("\"}, {\"placeholder\", \"").append(escEu(cf.title)).append("\"}").append(reqOpt).append("})");
                    } else if ("number".equals(cf.jsonType)) {
                        String numDef = cf.defaultVal.isEmpty() ? "0" : cf.defaultVal;
                        sb.append("vsui:numinput(\"").append(qid).append("\", ").append(numDef)
                          .append(", 2, {{\"name\", \"").append(cf.name).append("\"}, {\"placeholder\", \"").append(escEu(cf.title)).append("\"}").append(reqOpt).append("})");
                    } else if ("integer".equals(cf.jsonType)) {
                        String intDef = cf.defaultVal.isEmpty() ? "0" : cf.defaultVal;
                        sb.append("vsui:numinput(\"").append(qid).append("\", ").append(intDef)
                          .append(", 0, {{\"name\", \"").append(cf.name).append("\"}, {\"placeholder\", \"").append(escEu(cf.title)).append("\"}").append(reqOpt).append("})");
                    } else if ("date".equals(cf.format)) {
                        sb.append("vsui:dateinput(\"").append(qid).append("\", \"").append(escEu(cf.defaultVal))
                          .append("\", {{\"name\", \"").append(cf.name).append("\"}").append(reqOpt).append("})");
                    } else {
                        String inpType = "email".equals(cf.format) ? "email" : ("date-time".equals(cf.format) ? "datetime-local" : "text");
                        sb.append("vsui:input(\"").append(qid).append("\", \"").append(escEu(cf.defaultVal))
                          .append("\", {{\"name\", \"").append(cf.name).append("\"}, {\"type\", \"").append(inpType).append("\"}, {\"placeholder\", \"").append(escEu(cf.title)).append("\"}").append(reqOpt).append("})");
                    }
                    sb.append(" & \"</div>\"\n");
                }
                sb.append("        mf_").append(ch.name).append(" &= \"</form>\"\n");
                sb.append("        sequence mfoot_").append(ch.name).append(" = \"<button type=\\\"button\\\" class=\\\"vs-button vs-btn-secondary\\\" data-vs-close=\\\"mdl_child_").append(ch.name).append("\\\">Abbrechen</button>\"\n");
                sb.append("        mfoot_").append(ch.name).append(" &= \"<button type=\\\"submit\\\" form=\\\"frm_child_").append(ch.name).append("\\\" class=\\\"vs-button vs-btn-primary\\\">💾 Speichern</button>\"\n");
                sb.append("        body_html &= vsui:modal(\"mdl_child_").append(ch.name).append("\", \"Neuer Eintrag: ").append(escEu(ch.title))
                  .append("\", mf_").append(ch.name).append(", mfoot_").append(ch.name).append(", {{\"max_width\", \"680px\"}})\n");
            }
            sb.append("    else\n");
            String childNames = String.join(", ", ent.children.stream().map(c -> escEu(escHtml(c.title))).toList());
            sb.append("        body_html &= vsui:panel(\"pnl_det_hint\", \"Kaskadierende Detail-Tabellen\", \"<p class=\\\"vs-crud-muted\\\">Nach dem Speichern erscheinen hier die Detail-Tabellen für: ")
              .append(childNames).append(".</p>\")\n");
            sb.append("    end if\n");
        }

        sb.append("    sequence toast_m = \"\"\n");
        sb.append("    if saved_flag > 0 then toast_m = \"Datensatz erfolgreich gespeichert.\" end if\n");
        sb.append("    page_html = crud_db:render_page(\"").append(escEu(ent.title)).append(" – Formular\", \"")
          .append(ent.name).append("\", \"").append(escEu(appTitle)).append("\", body_html, toast_m, \"success\")\n");
        sb.append("end if\n");
        sb.append("%><%- page_html %>");
        return sb.toString();
    }

    private String buildApiEsp(EntitySpec ent) {
        EntitySpec parent = ent.parentName != null ? entityByName.get(ent.parentName) : null;
        List<String> allCols = new ArrayList<>();
        if (parent != null) allCols.add(ent.fkColumn);
        for (FieldSpec f : ent.fields) allCols.add(f.name);
        String colList = String.join(", ", allCols);
        String placeholders = String.join(", ", allCols.stream().map(c -> "?").toList());
        String setClauses = String.join(", ", allCols.stream().map(c -> c + " = ?").toList());

        StringBuilder sb = new StringBuilder();
        sb.append("<%@ page include=\"").append(opts.dbInclude()).append(", std/json.e as json, std/text.e as text, crud_db.e as crud_db\" %>\n");
        sb.append("<%\n");
        sb.append("esp:set_content_type(\"application/json; charset=utf-8\")\n");
        sb.append("sequence out_json = \"{}\"\n");
        if (opts.authEnabled) {
            sb.append("if not crud_db:require_auth(ctx, 1) then\n");
            sb.append("    out_json = \"{\\\"ok\\\":false,\\\"error\\\":\\\"Unauthorized\\\"}\"\n");
            sb.append("else\n");
        }
        sb.append("integer conn = crud_db:open_app_db()\n");
        sb.append("sequence method = esp:ctx_get(ctx, \"method\", \"GET\")\n");
        sb.append("integer rec_id = crud_db:to_int(esp:ctx_get(ctx, \"id\", \"0\"), 0)\n\n");

        sb.append("if equal(method, \"POST\") or equal(method, \"PUT\") then\n");
        sb.append("    sequence vals = {}\n");
        sb.append("    sequence api_err = \"\"\n");
        if (parent != null) {
            sb.append("    integer p_fk = crud_db:to_int(esp:ctx_get(ctx, \"").append(ent.fkColumn).append("\", \"0\"), 0)\n");
            sb.append("    if p_fk <= 0 then api_err &= \"Bitte übergeordneten Eintrag (").append(escEu(parent.title)).append(") auswählen. \" end if\n");
            sb.append("    vals = append(vals, p_fk)\n");
        }
        for (FieldSpec f : ent.fields) {
            if (f.isBoolean()) sb.append("    vals = append(vals, crud_db:to_bool(esp:ctx_get(ctx, \"").append(f.name).append("\", \"0\")))\n");
            else if ("integer".equals(f.jsonType)) sb.append("    vals = append(vals, crud_db:to_int(esp:ctx_get(ctx, \"").append(f.name).append("\", \"").append(f.sqlDefault()).append("\"), 0))\n");
            else if ("number".equals(f.jsonType)) sb.append("    vals = append(vals, crud_db:to_num(esp:ctx_get(ctx, \"").append(f.name).append("\", \"").append(f.sqlDefault()).append("\"), 0.0))\n");
            else {
                sb.append("    sequence sv_").append(f.name).append(" = text:trim(esp:ctx_get(ctx, \"").append(f.name).append("\", \"").append(escEu(f.defaultVal)).append("\"))\n");
                if (f.required) {
                    sb.append("    if length(sv_").append(f.name).append(") = 0 then api_err &= \"Pflichtfeld '").append(escEu(f.title)).append("' fehlt. \" end if\n");
                }
                sb.append("    vals = append(vals, sv_").append(f.name).append(")\n");
            }
        }
        sb.append("    if length(api_err) > 0 then\n");
        sb.append("        esp:set_status(400)\n");
        sb.append("        out_json = \"{\\\"ok\\\":false,\\\"error\\\":\" & json:stringify(json:str(api_err)) & \"}\"\n");
        sb.append("    elsif equal(method, \"PUT\") and rec_id > 0 then\n");
        sb.append("        integer ur = db:exec(conn, \"UPDATE ").append(ent.name).append(" SET ").append(setClauses).append(" WHERE id = ?\", append(vals, rec_id))\n");
        sb.append("        if ur > 0 then\n");
        sb.append("            out_json = sprintf(\"{\\\"ok\\\":true,\\\"id\\\":%d}\", {rec_id})\n");
        sb.append("        else\n");
        sb.append("            esp:set_status(400)\n");
        sb.append("            out_json = \"{\\\"ok\\\":false,\\\"error\\\":\" & json:stringify(json:str(db:errmsg(conn))) & \"}\"\n");
        sb.append("        end if\n");
        sb.append("    else\n");
        if (opts.isPg()) {
            sb.append("        integer nid = crud_db:to_int(db:query_value(conn, \"INSERT INTO ").append(ent.name).append(" (").append(colList)
              .append(") VALUES (").append(placeholders).append(") RETURNING id\", vals, 0), 0)\n");
            sb.append("        if nid > 0 then\n");
            sb.append("            esp:set_status(201)\n");
            sb.append("            out_json = sprintf(\"{\\\"ok\\\":true,\\\"id\\\":%d}\", {nid})\n");
            sb.append("        else\n");
            sb.append("            esp:set_status(400)\n");
            sb.append("            out_json = \"{\\\"ok\\\":false,\\\"error\\\":\" & json:stringify(json:str(db:errmsg(conn))) & \"}\"\n");
            sb.append("        end if\n");
        } else {
            sb.append("        integer ir = db:exec(conn, \"INSERT INTO ").append(ent.name).append(" (").append(colList)
              .append(") VALUES (").append(placeholders).append(")\", vals)\n");
            sb.append("        if ir > 0 then\n");
            sb.append("            integer nid = db:last_insert_id(conn)\n");
            sb.append("            esp:set_status(201)\n");
            sb.append("            out_json = sprintf(\"{\\\"ok\\\":true,\\\"id\\\":%d}\", {nid})\n");
            sb.append("        else\n");
            sb.append("            esp:set_status(400)\n");
            sb.append("            out_json = \"{\\\"ok\\\":false,\\\"error\\\":\" & json:stringify(json:str(db:errmsg(conn))) & \"}\"\n");
            sb.append("        end if\n");
        }
        sb.append("    end if\n");
        sb.append("elsif equal(method, \"DELETE\") and rec_id > 0 then\n");
        sb.append("    integer dr = db:exec(conn, \"DELETE FROM ").append(ent.name).append(" WHERE id = ?\", {rec_id})\n");
        sb.append("    out_json = sprintf(\"{\\\"ok\\\":true,\\\"deleted\\\":%d}\", {rec_id})\n");
        sb.append("else\n");
        sb.append("    if rec_id > 0 then\n");
        sb.append("        sequence rows = db:query_assoc(conn, \"SELECT id, ").append(colList).append(" FROM ").append(ent.name).append(" WHERE id = ?\", {rec_id})\n");
        sb.append("        if length(rows) > 0 then\n");
        sb.append("            out_json = json:stringify(rows[1])\n");
        sb.append("        else\n");
        sb.append("            esp:set_status(404)\n");
        sb.append("            out_json = \"{\\\"error\\\":\\\"Not Found\\\"}\"\n");
        sb.append("        end if\n");
        sb.append("    else\n");
        sb.append("        integer req_page = crud_db:to_int(esp:ctx_get(ctx, \"page\", \"0\"), 0)\n");
        sb.append("        integer req_limit = crud_db:to_int(esp:ctx_get(ctx, \"limit\", \"0\"), 0)\n");
        sb.append("        sequence sort_col = text:lower(text:trim(esp:ctx_get(ctx, \"sort\", \"id\")))\n");
        sb.append("        sequence sort_dir = text:upper(text:trim(esp:ctx_get(ctx, \"dir\", \"DESC\")))\n");
        sb.append("        if not equal(sort_dir, \"ASC\") then sort_dir = \"DESC\" end if\n");
        sb.append("        sequence safe_sort = \"id\"\n");
        for (FieldSpec f : ent.fields) {
            sb.append("        if equal(sort_col, \"").append(f.name).append("\") then safe_sort = \"").append(f.name).append("\" end if\n");
        }
        sb.append("        sequence where_clause = \" WHERE 1=1\"\n");
        sb.append("        sequence qparams = {}\n");
        if (parent != null) {
            sb.append("        integer pid = crud_db:to_int(esp:ctx_get(ctx, \"").append(ent.fkColumn).append("\", \"0\"), 0)\n");
            sb.append("        if pid > 0 then\n");
            sb.append("            where_clause &= \" AND ").append(ent.fkColumn).append(" = ?\"\n");
            sb.append("            qparams = append(qparams, pid)\n");
            sb.append("        end if\n");
        }
        sb.append("        sequence list_sql = \"SELECT id, ").append(colList).append(" FROM ").append(ent.name).append("\" & where_clause & \" ORDER BY \" & safe_sort & \" \" & sort_dir\n");
        sb.append("        if req_page > 0 or req_limit > 0 then\n");
        sb.append("            if req_page < 1 then req_page = 1 end if\n");
        sb.append("            if req_limit < 1 then req_limit = crud_db:DEFAULT_PAGE_SIZE end if\n");
        sb.append("            if req_limit > 500 then req_limit = 500 end if\n");
        sb.append("            integer total_cnt = crud_db:to_int(db:query_value(conn, \"SELECT COUNT(*) FROM ").append(ent.name).append("\" & where_clause, qparams, 0), 0)\n");
        sb.append("            integer off_val = (req_page - 1) * req_limit\n");
        sb.append("            sequence rows = db:query_assoc(conn, list_sql & sprintf(\" LIMIT %d OFFSET %d\", {req_limit, off_val}), qparams)\n");
        sb.append("            integer pages = floor((total_cnt + req_limit - 1) / req_limit)\n");
        sb.append("            if pages < 1 then pages = 1 end if\n");
        sb.append("            out_json = sprintf(\"{\\\"items\\\":%s,\\\"total\\\":%d,\\\"page\\\":%d,\\\"limit\\\":%d,\\\"pages\\\":%d}\", {json:stringify(json:array(rows)), total_cnt, req_page, req_limit, pages})\n");
        sb.append("        else\n");
        sb.append("            sequence rows = db:query_assoc(conn, list_sql, qparams)\n");
        sb.append("            out_json = json:stringify(json:array(rows))\n");
        sb.append("        end if\n");
        sb.append("    end if\n");
        sb.append("end if\n");
        sb.append("crud_db:close_app_db(conn)\n");
        if (opts.authEnabled) {
            sb.append("end if\n");
        }
        sb.append("%><%- out_json %>");
        return sb.toString();
    }

    private String buildExportEsp(EntitySpec ent, String appTitle) {
        EntitySpec parent = ent.parentName != null ? entityByName.get(ent.parentName) : null;
        List<String> colNames = new ArrayList<>();
        List<String> headerTitles = new ArrayList<>();
        colNames.add("id");
        headerTitles.add("ID");
        if (parent != null) {
            colNames.add(ent.fkColumn);
            headerTitles.add(parent.title + " ID");
        }
        for (FieldSpec f : ent.fields) {
            colNames.add(f.name);
            headerTitles.add(f.title);
        }

        StringBuilder sb = new StringBuilder();
        sb.append("<%@ page include=\"").append(opts.dbInclude())
          .append(", std/csv.e as csv, std/excel.e as excel, std/pdf_report.e as pdf, std/io.e as io, std/filesys.e as fs, std/text.e as text, crud_db.e as crud_db\" %>\n");
        sb.append("<%\n");
        sb.append("sequence out_data = \"\"\n");
        if (opts.authEnabled) {
            sb.append("if crud_db:require_auth(ctx, 1) then\n");
        }
        sb.append("sequence fmt = text:lower(text:trim(esp:ctx_get(ctx, \"format\", \"csv\")))\n");
        sb.append("integer conn = crud_db:open_app_db()\n");
        sb.append("sequence sql = \"SELECT ").append(String.join(", ", colNames)).append(" FROM ").append(ent.name).append(" WHERE 1=1\"\n");
        sb.append("sequence qparams = {}\n");
        if (parent != null) {
            sb.append("integer pid = crud_db:to_int(esp:ctx_get(ctx, \"").append(ent.fkColumn).append("\", \"0\"), 0)\n");
            sb.append("if pid > 0 then\n");
            sb.append("    sql &= \" AND ").append(ent.fkColumn).append(" = ?\"\n");
            sb.append("    qparams = append(qparams, pid)\n");
            sb.append("end if\n");
        }
        sb.append("sql &= \" ORDER BY id DESC\"\n");
        sb.append("sequence rows = db:query(conn, sql, qparams)\n");
        sb.append("crud_db:close_app_db(conn)\n\n");

        sb.append("sequence hdrs = {");
        for (int i = 0; i < headerTitles.size(); i++) {
            if (i > 0) sb.append(", ");
            sb.append("\"").append(escEu(headerTitles.get(i))).append("\"");
        }
        sb.append("}\n");

        sb.append("if equal(fmt, \"xlsx\") or equal(fmt, \"excel\") then\n");
        sb.append("    sequence tmp_f = crud_db:APP_DIR & \"/data/export_").append(ent.name).append(".xlsx\"\n");
        sb.append("    integer ok = excel:export_table(tmp_f, hdrs, rows, \"").append(escEu(ent.title)).append("\")\n");
        sb.append("    if ok then\n");
        sb.append("        object raw = io:read_file(tmp_f)\n");
        sb.append("        integer del_ok = fs:delete_file(tmp_f)\n");
        sb.append("        if sequence(raw) then out_data = raw end if\n");
        sb.append("        esp:set_content_type(\"application/vnd.openxmlformats-officedocument.spreadsheetml.sheet\")\n");
        sb.append("        esp:set_header(\"Content-Disposition\", \"attachment; filename=\\\"").append(ent.name).append(".xlsx\\\"\")\n");
        sb.append("    else\n");
        sb.append("        esp:set_status(500)\n");
        sb.append("        out_data = \"Excel-Export fehlgeschlagen\"\n");
        sb.append("    end if\n");
        sb.append("elsif equal(fmt, \"pdf\") then\n");
        sb.append("    sequence tmp_f = crud_db:APP_DIR & \"/data/export_").append(ent.name).append(".pdf\"\n");
        sb.append("    integer ok = pdf:export_table(tmp_f, \"").append(escEu(ent.title)).append(" – ").append(escEu(appTitle)).append("\", hdrs, rows)\n");
        sb.append("    if ok then\n");
        sb.append("        object raw = io:read_file(tmp_f)\n");
        sb.append("        integer del_ok = fs:delete_file(tmp_f)\n");
        sb.append("        if sequence(raw) then out_data = raw end if\n");
        sb.append("        esp:set_content_type(\"application/pdf\")\n");
        sb.append("        esp:set_header(\"Content-Disposition\", \"attachment; filename=\\\"").append(ent.name).append(".pdf\\\"\")\n");
        sb.append("    else\n");
        sb.append("        esp:set_status(500)\n");
        sb.append("        out_data = \"PDF-Export fehlgeschlagen\"\n");
        sb.append("    end if\n");
        sb.append("else\n");
        sb.append("    out_data = csv:to_csv(hdrs, rows, ';')\n");
        sb.append("    esp:set_content_type(\"text/csv; charset=utf-8\")\n");
        sb.append("    esp:set_header(\"Content-Disposition\", \"attachment; filename=\\\"").append(ent.name).append(".csv\\\"\")\n");
        sb.append("end if\n");
        if (opts.authEnabled) {
            sb.append("end if\n");
        }
        sb.append("%><%- out_data %>");
        return sb.toString();
    }

    private String buildLoginEsp(String appTitle) {
        StringBuilder sb = new StringBuilder();
        sb.append("<%@ page include=\"").append(opts.dbInclude()).append(", std/auth.e as auth, std/json.e as json, std/text.e as text, crud_db.e as crud_db\" %>\n");
        sb.append("<%\n");
        sb.append("sequence method = esp:ctx_get(ctx, \"method\", \"GET\")\n");
        sb.append("sequence err_msg = \"\"\n");
        sb.append("integer logged_in = 0\n");
        sb.append("if equal(method, \"POST\") then\n");
        sb.append("    sequence uname = text:trim(esp:ctx_get(ctx, \"username\", \"\"))\n");
        sb.append("    sequence pw = esp:ctx_get(ctx, \"password\", \"\")\n");
        sb.append("    integer conn = crud_db:open_app_db()\n");
        sb.append("    sequence row = db:query_one(conn, \"SELECT username, password_hash, role FROM crud_users WHERE username = ?\", {uname})\n");
        sb.append("    crud_db:close_app_db(conn)\n");
        sb.append("    if length(row) >= 3 and auth:verify_password(pw, row[2]) then\n");
        sb.append("        sequence payload = \"{\\\"user\\\":\" & json:stringify(json:str(row[1])) & \",\\\"role\\\":\" & json:stringify(json:str(row[3])) & \"}\"\n");
        sb.append("        sequence tok = auth:create_jwt(payload, crud_db:AUTH_SECRET, 28800)\n");
        sb.append("        esp:set_cookie(\"crud_session\", tok, 28800, \"/\", 1, 0, \"Lax\")\n");
        sb.append("        esp:redirect(\"/\", 302)\n");
        sb.append("        logged_in = 1\n");
        sb.append("    else\n");
        sb.append("        err_msg = \"Ungültiger Benutzername oder Passwort.\"\n");
        sb.append("    end if\n");
        sb.append("end if\n");
        sb.append("sequence html = \"\"\n");
        sb.append("if not logged_in then\n");
        sb.append("    html = \"<!DOCTYPE html><html lang=\\\"de\\\"><head><meta charset=\\\"UTF-8\\\"><title>Anmelden – ").append(escEu(escHtml(appTitle))).append("</title>\"\n");
        sb.append("    html &= \"<link rel=\\\"stylesheet\\\" href=\\\"/css/crud-vsui.css\\\"></head><body style=\\\"display:flex;align-items:center;justify-content:center;min-height:100vh;\\\">\"\n");
        sb.append("    html &= \"<div style=\\\"background:#fff;padding:28px;border-radius:8px;box-shadow:0 4px 18px rgba(0,0,0,.1);width:360px;\\\">\"\n");
        sb.append("    html &= \"<h2 style=\\\"margin-top:0;\\\">").append(escEu(escHtml(appTitle))).append("</h2>\"\n");
        sb.append("    if length(err_msg) > 0 then html &= \"<div class=\\\"vs-alert vs-alert-err\\\">\" & esp:escape_html(err_msg) & \"</div>\" end if\n");
        sb.append("    html &= \"<form method=\\\"POST\\\" action=\\\"/login\\\">\"\n");
        sb.append("    html &= \"<label style=\\\"display:block;margin-bottom:6px;font-weight:600;\\\">Benutzername</label>\"\n");
        sb.append("    html &= \"<input type=\\\"text\\\" name=\\\"username\\\" required style=\\\"width:100%;padding:8px;margin-bottom:12px;border:1px solid #cbd5e1;border-radius:4px;\\\">\"\n");
        sb.append("    html &= \"<label style=\\\"display:block;margin-bottom:6px;font-weight:600;\\\">Passwort</label>\"\n");
        sb.append("    html &= \"<input type=\\\"password\\\" name=\\\"password\\\" required style=\\\"width:100%;padding:8px;margin-bottom:16px;border:1px solid #cbd5e1;border-radius:4px;\\\">\"\n");
        sb.append("    html &= \"<button type=\\\"submit\\\" class=\\\"vs-button vs-btn-primary\\\" style=\\\"width:100%;\\\">Anmelden</button></form></div></body></html>\"\n");
        sb.append("end if\n");
        sb.append("%><%- html %>");
        return sb.toString();
    }

    private String buildLogoutEsp() {
        return """
                <%@ page include="std/esp.e as esp" %>
                <%
                esp:delete_cookie("crud_session", "/")
                esp:redirect("/login", 302)
                %>""";
    }

    private String buildCrudVsuiStylesheet() {
        return """
                /* VS-UI High-Density CRUD Layout Supplement (builds on vs.css & globalblauklein.css) */
                * { box-sizing: border-box; }
                body {
                  margin: 0;
                  font-family: system-ui, -apple-system, "Segoe UI", Roboto, sans-serif;
                  background: #f1f5f9;
                  color: #1e293b;
                }
                .vs-crud-topbar {
                  background: var(--vs-blau, #41518b);
                  color: #ffffff;
                  padding: 8px 18px;
                  display: flex;
                  align-items: center;
                  justify-content: space-between;
                  flex-wrap: wrap;
                  gap: 10px;
                  box-shadow: 0 2px 6px rgba(15, 23, 42, 0.16);
                  position: sticky;
                  top: 0;
                  z-index: 50;
                }
                .vs-crud-topbar-left {
                  display: flex;
                  align-items: center;
                  gap: 16px;
                  flex-wrap: wrap;
                }
                .vs-crud-brand {
                  color: #ffffff;
                  font-weight: 700;
                  font-size: 15px;
                  text-decoration: none;
                  letter-spacing: 0.2px;
                }
                .vs-crud-nav { display: flex; gap: 4px; flex-wrap: wrap; }
                .vs-crud-nav-item {
                  color: rgba(255, 255, 255, 0.88);
                  text-decoration: none;
                  padding: 5px 11px;
                  border-radius: 4px;
                  font-size: 13px;
                  font-weight: 500;
                }
                .vs-crud-nav-item:hover, .vs-crud-nav-item.active {
                  background: rgba(255, 255, 255, 0.18);
                  color: #ffffff;
                  font-weight: 600;
                }
                .vs-crud-main {
                  max-width: 1260px;
                  margin: 16px auto 40px;
                  padding: 0 16px;
                }
                .vs-crud-breadcrumbs {
                  font-size: 12.5px;
                  color: #64748b;
                  margin-bottom: 10px;
                }
                .vs-crud-breadcrumbs a { color: var(--vs-blau, #41518b); text-decoration: none; font-weight: 500; }
                .vs-crud-breadcrumbs .sep { margin: 0 6px; }
                .vs-crud-header {
                  display: flex;
                  justify-content: space-between;
                  align-items: center;
                  flex-wrap: wrap;
                  gap: 10px;
                  margin-bottom: 14px;
                }
                .vs-crud-header h1 { margin: 0; font-size: 20px; color: var(--vs-blau, #41518b); }
                .vs-crud-muted { color: #64748b; font-size: 12.5px; margin: 2px 0 0; }
                .vs-crud-actions, .vs-crud-row-actions, .vs-crud-kpi-actions {
                  display: flex;
                  gap: 6px;
                  flex-wrap: wrap;
                  align-items: center;
                }
                .vs-crud-kpi-grid {
                  display: grid;
                  grid-template-columns: repeat(auto-fill, minmax(270px, 1fr));
                  gap: 14px;
                  margin-bottom: 16px;
                }
                .vs-crud-kpi-box {
                  display: flex;
                  flex-direction: column;
                  gap: 8px;
                }
                .vs-crud-kpi-box .vs-stat-card { width: 100%; margin: 0; }
                .vs-crud-toolbar {
                  display: flex;
                  gap: 8px;
                  flex-wrap: wrap;
                  align-items: center;
                }
                .vs-crud-form-grid {
                  display: grid;
                  grid-template-columns: repeat(auto-fill, minmax(250px, 1fr));
                  gap: 12px 16px;
                }
                .vs-crud-field {
                  display: flex;
                  flex-direction: column;
                  gap: 4px;
                }
                .vs-crud-field .vs-label { font-size: 12px; font-weight: 600; }
                .vs-crud-field .vs-input,
                .vs-crud-field .vs-combo,
                .vs-crud-field textarea.vs-input {
                  width: 100%;
                  padding: 6px 8px;
                  min-height: 30px;
                  border-radius: 4px;
                  font-size: 13px;
                }
                .vs-crud-form-actions { grid-column: 1 / -1; margin-top: 6px; }
                .vs-crud-delete-bar {
                  margin-top: 14px;
                  padding-top: 12px;
                  border-top: 1px solid #d9e1ec;
                }
                .vs-crud-section-head {
                  display: flex;
                  justify-content: space-between;
                  align-items: center;
                  flex-wrap: wrap;
                  gap: 10px;
                  margin-bottom: 12px;
                }
                .vs-crud-detail-meta {
                  display: flex;
                  align-items: center;
                  gap: 10px;
                  flex-wrap: wrap;
                }
                .vs-crud-empty {
                  padding: 20px 16px;
                  text-align: center;
                  color: #64748b;
                  font-size: 13px;
                  border: 1px dashed #cbd5e1;
                  border-radius: 6px;
                  background: rgba(148, 163, 184, 0.06);
                }
                .vs-crud-modal-grid {
                  display: grid;
                  grid-template-columns: repeat(2, minmax(0, 1fr));
                  gap: 14px 18px;
                }
                .vs-crud-field-wide { grid-column: 1 / -1; }
                @media (max-width: 600px) {
                  .vs-crud-modal-grid { grid-template-columns: 1fr; }
                }
                .vs-crud-del-msg {
                  margin: 0;
                  font-size: 14px;
                  font-weight: 500;
                  line-height: 1.5;
                }
                .vs-modal-footer {
                  background: #f8fafc;
                }
                .blocker:has(.vs-modal-dialog) {
                  opacity: 1 !important;
                }
                .vs-modal-dialog {
                  opacity: 1 !important;
                  background: var(--vs-panel-bgcolor, #ffffff) !important;
                }
                [data-theme="dark"] .vs-modal-footer {
                  background: #172033;
                  border-top-color: #334155 !important;
                }
                [data-theme="dark"] .vs-crud-empty {
                  border-color: #334155;
                  color: #94a3b8;
                }
                .vsgrid-container {
                  border: 1px solid #d9e1ec;
                  border-radius: 6px;
                }
                .vsgrid-container .vs-spreadsheet-search {
                  padding: 6px 10px;
                  border: none;
                  border-bottom: 1px solid #d9e1ec;
                  font-size: 13px;
                  outline: none;
                }
                .vsgrid-container .vs-tbody-tr:hover {
                  background-color: rgba(65, 81, 139, 0.08) !important;
                }
                .vs-inline-form { display: inline; margin: 0; }
                .vs-button {
                  display: inline-flex;
                  align-items: center;
                  justify-content: center;
                  gap: 5px;
                  text-decoration: none;
                  padding: 6px 13px;
                  border-radius: 5px;
                  border: 1px solid transparent;
                  cursor: pointer;
                  font-size: 12.5px;
                  font-weight: 600;
                  line-height: 1.3;
                  transition: background 0.15s ease, border-color 0.15s ease;
                }
                .vs-btn-sm { padding: 4px 9px; font-size: 12px; }
                .vs-btn-primary { background: var(--vs-blau, #41518b); color: #ffffff; }
                .vs-btn-primary:hover { background: #2f3d70; color: #ffffff; }
                .vs-btn-secondary { background: #e2e8f0; color: #1e293b; border-color: #cbd5e1; }
                .vs-btn-secondary:hover { background: #cbd5e1; color: #0f172a; }
                .vs-btn-ghost { background: transparent; color: var(--vs-blau, #41518b); border-color: #cbd5e1; }
                .vs-btn-ghost:hover { background: #e2e8f0; }
                .vs-btn-danger { background: #dc2626; color: #ffffff; }
                .vs-btn-danger:hover { background: #b91c1c; color: #ffffff; }
                .vs-badge {
                  display: inline-block;
                  padding: 2px 8px;
                  border-radius: 999px;
                  font-size: 11.5px;
                  font-weight: 600;
                  text-decoration: none;
                }
                .vs-badge-ok { background: #dcfce7; color: #166534; }
                .vs-badge-muted { background: #e2e8f0; color: #475569; }
                .vs-badge-info { background: #dbeafe; color: #1e40af; }
                .vs-crud-link { color: var(--vs-blau, #41518b); text-decoration: none; font-weight: 600; }
                .vs-crud-link:hover { text-decoration: underline; }
                .vs-crud-num { display: block; text-align: right; font-variant-numeric: tabular-nums; font-family: monospace; }
                .vs-alert { padding: 9px 14px; border-radius: 5px; margin-bottom: 12px; font-size: 13px; font-weight: 500; }
                .vs-alert-ok { background: #dcfce7; border: 1px solid #86efac; color: #166534; }
                .vs-alert-err { background: #fee2e2; border: 1px solid #fca5a5; color: #991b1b; }
                .vs-crud-tree { list-style: none; padding-left: 0; margin: 0; }
                .vs-crud-tree li { padding: 5px 0; font-size: 13px; }
                .vs-panel { border-radius: 6px; overflow: hidden; box-shadow: 0 1px 4px rgba(15, 23, 42, 0.07); }
                .vs-panel-content { color: #1e293b; }
                .vsgrid-container .vs-tbody-td { padding: 7px 10px; vertical-align: middle; font-size: 13px; }
                .vsgrid-container .vs-thead-th { padding: 8px 10px; font-size: 12px; text-align: left; }
                [data-theme="dark"] .vsgrid-container { border-color: #334155; }
                [data-theme="dark"] .vsgrid-container .vs-spreadsheet-search { border-bottom-color: #334155; }

                /* VS-UI Dark Theme Adjustments */
                [data-theme="dark"] .vs-crud-topbar { background: #1e293b; border-bottom: 1px solid #334155; }
                [data-theme="dark"] .vs-crud-header h1 { color: #93c5fd; }
                [data-theme="dark"] .vs-crud-breadcrumbs, [data-theme="dark"] .vs-crud-muted { color: #94a3b8; }
                [data-theme="dark"] .vs-crud-breadcrumbs a, [data-theme="dark"] .vs-crud-link { color: #38bdf8; }
                [data-theme="dark"] .vs-panel-content { color: #f1f5f9; }
                [data-theme="dark"] .vs-btn-secondary { background: #334155; color: #f1f5f9; border-color: #475569; }
                [data-theme="dark"] .vs-btn-ghost { color: #93c5fd; border-color: #475569; }
                [data-theme="dark"] .vs-btn-ghost:hover { background: #334155; }
                [data-theme="dark"] .vs-crud-delete-bar { border-top-color: #334155; }
                [data-theme="dark"] .vs-badge-ok { background: rgba(22,163,74,0.25); color: #86efac; }
                [data-theme="dark"] .vs-badge-muted { background: #334155; color: #cbd5e1; }
                [data-theme="dark"] .vs-badge-info { background: rgba(56,189,248,0.22); color: #7dd3fc; }
                [data-theme="dark"] .vs-alert-ok { background: rgba(22,163,74,0.22); border-color: #22c55e; color: #bbf7d0; }
                [data-theme="dark"] .vs-alert-err { background: rgba(220,38,38,0.22); border-color: #ef4444; color: #fecaca; }
                """;
    }

    private String buildReadme(String appTitle) {
        StringBuilder sb = new StringBuilder();
        sb.append("# ").append(appTitle).append("\n\n");
        sb.append("Automatisch generiert aus einem JSON-Schema via `euphorix --crud-gen`.\n\n");
        sb.append("## Starten\n\n```bash\n");
        sb.append("# Mit lokalem Euphorix:\n./euphorix-httpd httpd.json\n\n");
        sb.append("# Oder mit dem autarken Single-Binary:\n./euphorix-standalone --serve httpd.json\n```\n\n");
        sb.append("## Generierte Entitäten & Direkteinstiege\n\n");
        for (EntitySpec ent : entities) {
            sb.append("- **").append(ent.title).append("** (`").append(ent.name).append("`): ")
              .append("Liste `/").append(ent.name).append("`, Formular `/").append(ent.name)
              .append("_form`, JSON API `/api_").append(ent.name).append("`\n");
        }
        return sb.toString();
    }

    // =========================================================================
    // Helpers & CLI Entry Point
    // =========================================================================

    private static String slugify(String raw) {
        if (raw == null) return "";
        String s = raw.toLowerCase(Locale.ROOT)
                .replace("ä", "ae").replace("ö", "oe").replace("ü", "ue").replace("ß", "ss");
        s = s.replaceAll("[^a-z0-9]+", "_").replaceAll("^_+|_+$", "");
        if (!s.isEmpty() && Character.isDigit(s.charAt(0))) s = "e_" + s;
        return s;
    }

    private static String capitalize(String s) {
        if (s == null || s.isEmpty()) return "";
        String clean = s.replace('_', ' ');
        return Character.toUpperCase(clean.charAt(0)) + clean.substring(1);
    }

    private static String escHtml(String s) {
        if (s == null) return "";
        return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;");
    }

    private static String escEu(String s) {
        if (s == null) return "";
        return s.replace("\\", "\\\\").replace("\"", "\\\"").replace("\n", "\\n").replace("\r", "");
    }

    public static int runCli(String[] args) {
        String schemaPath = null;
        String outDir = null;
        Options opts = new Options();
        for (int i = 0; i < args.length; i++) {
            String a = args[i];
            if ("-h".equals(a) || "--help".equals(a)) {
                System.out.println("Verwendung: euphorix --crud-gen <schema.json> [-o <ausgabe_verzeichnis>] [optionen]");
                System.out.println();
                System.out.println("Generiert eine komplette, kaskadierende CRUD-Webanwendung (ESP + SQLite/PostgreSQL + Migrate + JSON-API + CSV/XLSX/PDF-Export)");
                System.out.println("aus einem JSON-Schema inkl. Detail-Formularen, Pagination/Sortierung und Direkteinstieg für jedes Subschema.");
                System.out.println();
                System.out.println("Optionen:");
                System.out.println("  -o, --out <dir>          Ausgabeverzeichnis");
                System.out.println("  --db <backend>           Datenbank-Backend: sqlite (Standard), pgsql, embedded-pgsql");
                System.out.println("  --pg-url <conninfo>      PostgreSQL-Verbindungsstring (für --db pgsql)");
                System.out.println("  --pg-port <port>         Port für Embedded PostgreSQL (Standard: 54339)");
                System.out.println("  --pg-db <name>           Datenbankname für Embedded PostgreSQL (Standard: euphorix_crud)");
                System.out.println("  --auth                   Aktiviert PBKDF2-Login, Session-Cookies & geschützte Routen/APIs");
                System.out.println("  --admin-user <name>      Standard-Admin-Benutzername bei --auth (Standard: admin)");
                System.out.println("  --admin-pass <pass>      Standard-Admin-Passwort bei --auth (Standard: admin123)");
                System.out.println("  --page-size <n>          Einträge pro Seite in Listenansichten (Standard: 25)");
                return 0;
            } else if (("-o".equals(a) || "--out".equals(a)) && i + 1 < args.length) {
                outDir = args[++i];
            } else if (a.startsWith("-o=")) {
                outDir = a.substring(3);
            } else if (a.startsWith("--out=")) {
                outDir = a.substring(6);
            } else if ("--db".equals(a) && i + 1 < args.length) {
                opts.dbBackend = args[++i].toLowerCase(Locale.ROOT);
            } else if (a.startsWith("--db=")) {
                opts.dbBackend = a.substring(5).toLowerCase(Locale.ROOT);
            } else if ("--pg-url".equals(a) && i + 1 < args.length) {
                opts.pgConnStr = args[++i];
            } else if ("--pg-port".equals(a) && i + 1 < args.length) {
                opts.pgPort = Integer.parseInt(args[++i]);
            } else if ("--pg-db".equals(a) && i + 1 < args.length) {
                opts.pgDbName = args[++i];
            } else if ("--auth".equals(a)) {
                opts.authEnabled = true;
            } else if ("--admin-user".equals(a) && i + 1 < args.length) {
                opts.adminUser = args[++i];
            } else if ("--admin-pass".equals(a) && i + 1 < args.length) {
                opts.adminPass = args[++i];
            } else if ("--page-size".equals(a) && i + 1 < args.length) {
                opts.pageSize = Math.max(1, Integer.parseInt(args[++i]));
            } else if (!a.startsWith("-")) {
                if (schemaPath == null) schemaPath = a;
                else if (outDir == null) outDir = a;
            }
        }
        if (schemaPath == null) {
            System.err.println("Fehler: Bitte ein JSON-Schema angeben: euphorix --crud-gen <schema.json> -o <zielverzeichnis>");
            return 1;
        }
        Path schemaFile = Path.of(schemaPath);
        if (!Files.isRegularFile(schemaFile)) {
            System.err.println("Fehler: Schema-Datei nicht gefunden: " + schemaFile.toAbsolutePath());
            return 1;
        }
        if (outDir == null || outDir.isBlank()) {
            String base = schemaFile.getFileName().toString().replaceAll("\\.schema\\.json$|\\.json$", "");
            outDir = "crud_" + slugify(base);
        }

        try {
            JsonNode root = JSON.readTree(Files.readString(schemaFile, StandardCharsets.UTF_8));
            CrudGenerator gen = new CrudGenerator(root, opts);
            gen.parse();
            Path target = Path.of(outDir).toAbsolutePath().normalize();
            gen.generate(target);

            System.out.println("=====================================================================");
            System.out.println("  Euphorix CRUD-Generator erfolgreich abgeschlossen!");
            System.out.println("=====================================================================");
            System.out.println("  Schema   : " + schemaFile.toAbsolutePath().normalize());
            System.out.println("  Ziel     : " + target);
            System.out.println("  Datenbank: " + opts.dbBackend + (opts.authEnabled ? " (mit PBKDF2-Auth)" : ""));
            System.out.println("  Entitäten: " + String.join(" -> ", gen.entities.stream().map(e -> e.title + " (" + e.name + ")").toList()));
            System.out.println("  Starten  : ./euphorix-httpd \"" + target.resolve("httpd.json") + "\"");
            System.out.println("=====================================================================");
            return 0;
        } catch (Exception e) {
            System.err.println("[CRUD-GEN] Fehler: " + e.getMessage());
            return 1;
        }
    }
}
