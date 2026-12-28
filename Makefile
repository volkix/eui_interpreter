# ==============================================================================
# Euphorix 1.2.1 (Java 25 High-Performance VM for OpenEuphoria Syntax)
# ==============================================================================

JDK25_HOME     ?= $(if $(wildcard /home/volkix/prg/jdk25/bin/java),/home/volkix/prg/jdk25,$(if $(JAVA_HOME),$(JAVA_HOME),/usr/lib/jvm/java-25-openjdk))
JAVA           := $(if $(wildcard $(JDK25_HOME)/bin/java),$(JDK25_HOME)/bin/java,java)
MVN            := $(if $(wildcard $(JDK25_HOME)/bin/java),JAVA_HOME=$(JDK25_HOME) mvn,mvn)
JAVA_SRCS      := $(wildcard java/src/main/java/eu/*.java java/src/main/java/eu/machine/*.java)
JAVA_JAR       := euphorix.jar
JAVA_AOT       := euphorix.aot
JAVA_BIN       := euphorix
JAVA_RT_JAR    := runtime.jar
JAVA_RT_AOT    := runtime.aot
JAVA_RT_BIN    := euphorix-rt
HTTPD_BIN      := euphorix-httpd
STANDALONE_BIN := euphorix-standalone
AOT_TRAIN      := tools/aot_train.ex
EU_STDLIB      := $(wildcard eu_include/std/*.e eu_include/std/*/*.e eu_include/euphoria/*.e)

.PHONY: all java fatjar runtime aot httpd standalone test test-java test-standalone website clean

all: java runtime aot httpd standalone

java: $(JAVA_JAR) $(JAVA_BIN) $(JAVA_RT_JAR) $(JAVA_RT_BIN) $(HTTPD_BIN) $(JAVA_AOT) $(JAVA_RT_AOT)

fatjar: $(JAVA_JAR) $(JAVA_RT_JAR)

runtime: $(JAVA_RT_JAR) $(JAVA_RT_BIN) $(JAVA_RT_AOT)

aot: $(JAVA_AOT) $(JAVA_RT_AOT)

httpd: $(HTTPD_BIN) $(JAVA_AOT)

$(JAVA_JAR): pom.xml $(JAVA_SRCS) $(EU_STDLIB)
	@rm -rf java/target/classes/eu_include
	$(MVN) package -DskipTests
	@ln -sf $(JAVA_JAR) eui.jar

$(JAVA_RT_JAR): $(JAVA_JAR)
	@ln -sf $(JAVA_RT_JAR) euphorix-rt.jar

$(JAVA_BIN): $(JAVA_JAR)
	@printf '%s\n' \
		'#!/usr/bin/env bash' \
		'DIR="$$(cd "$$(dirname "$${BASH_SOURCE[0]}")" && pwd)"' \
		'AOT_OPTS=()' \
		'if [ -z "$${EUPHORIX_NO_AOT:-}" ] && [ -f "$$DIR/$(JAVA_AOT)" ] && [ ! "$$DIR/$(JAVA_JAR)" -nt "$$DIR/$(JAVA_AOT)" ]; then' \
		'    AOT_OPTS=(-XX:AOTCache="$$DIR/$(JAVA_AOT)")' \
		'fi' \
		'TLS_OPTS=()' \
		'if [ "$${EUPHORIX_INSECURE_TLS:-0}" = "1" ]; then' \
		'    TLS_OPTS=(-Djdk.internal.httpclient.disableHostnameVerification=true)' \
		'fi' \
		'exec $(JAVA) --enable-native-access=ALL-UNNAMED -Dfile.encoding=UTF-8 "$${TLS_OPTS[@]}" "$${AOT_OPTS[@]}" -jar "$$DIR/$(JAVA_JAR)" "$$@"' \
		> $(JAVA_BIN)
	@chmod +x $(JAVA_BIN)
	@ln -sf $(JAVA_BIN) eui-java
	@ln -sf $(JAVA_BIN) eux

$(JAVA_RT_BIN): $(JAVA_RT_JAR)
	@printf '%s\n' \
		'#!/usr/bin/env bash' \
		'DIR="$$(cd "$$(dirname "$${BASH_SOURCE[0]}")" && pwd)"' \
		'AOT_OPTS=()' \
		'if [ -z "$${EUPHORIX_NO_AOT:-}" ] && [ -f "$$DIR/$(JAVA_RT_AOT)" ] && [ ! "$$DIR/$(JAVA_RT_JAR)" -nt "$$DIR/$(JAVA_RT_AOT)" ]; then' \
		'    AOT_OPTS=(-XX:AOTCache="$$DIR/$(JAVA_RT_AOT)")' \
		'fi' \
		'TLS_OPTS=()' \
		'if [ "$${EUPHORIX_INSECURE_TLS:-0}" = "1" ]; then' \
		'    TLS_OPTS=(-Djdk.internal.httpclient.disableHostnameVerification=true)' \
		'fi' \
		'exec $(JAVA) --enable-native-access=ALL-UNNAMED -Dfile.encoding=UTF-8 "$${TLS_OPTS[@]}" "$${AOT_OPTS[@]}" -jar "$$DIR/$(JAVA_RT_JAR)" "$$@"' \
		> $(JAVA_RT_BIN)
	@chmod +x $(JAVA_RT_BIN)
	@ln -sf $(JAVA_RT_BIN) runtime
	@ln -sf $(JAVA_RT_BIN) eui-rt

$(HTTPD_BIN): $(JAVA_BIN)
	@printf '%s\n' \
		'#!/usr/bin/env bash' \
		'DIR="$$(cd "$$(dirname "$${BASH_SOURCE[0]}")" && pwd)"' \
		'exec "$$DIR/$(JAVA_BIN)" --serve "$$@"' \
		> $(HTTPD_BIN)
	@chmod +x $(HTTPD_BIN)

$(JAVA_AOT): $(JAVA_JAR) $(AOT_TRAIN)
	@rm -f $(JAVA_AOT) $(JAVA_AOT).config
	@DIR="$$(pwd)"; \
	$(JAVA) --enable-native-access=ALL-UNNAMED -Dfile.encoding=UTF-8 \
		-XX:AOTCacheOutput="$$DIR/$(JAVA_AOT)" -jar "$$DIR/$(JAVA_JAR)" "$$DIR/$(AOT_TRAIN)" >/dev/null
	@echo "[AOT] Erstellt: $(JAVA_AOT) ($$(du -h $(JAVA_AOT) | awk '{print $$1}'))"

$(JAVA_RT_AOT): $(JAVA_RT_JAR) $(JAVA_JAR) $(AOT_TRAIN)
	@rm -f $(JAVA_RT_AOT) $(JAVA_RT_AOT).config
	@DIR="$$(pwd)"; TMP_EXB="$$(mktemp /tmp/euphorix-aot-train-XXXXXX.exb)"; \
	trap 'rm -f "$$TMP_EXB"' EXIT; \
	$(JAVA) --enable-native-access=ALL-UNNAMED -Dfile.encoding=UTF-8 -jar "$$DIR/$(JAVA_JAR)" --compile "$$DIR/$(AOT_TRAIN)" -o "$$TMP_EXB" >/dev/null; \
	$(JAVA) --enable-native-access=ALL-UNNAMED -Dfile.encoding=UTF-8 \
		-XX:AOTCacheOutput="$$DIR/$(JAVA_RT_AOT)" -jar "$$DIR/$(JAVA_RT_JAR)" "$$TMP_EXB" >/dev/null
	@echo "[AOT] Erstellt: $(JAVA_RT_AOT) ($$(du -h $(JAVA_RT_AOT) | awk '{print $$1}'))"

standalone: $(STANDALONE_BIN)

$(STANDALONE_BIN): $(JAVA_JAR) $(JAVA_RT_JAR) tools/build_standalone.sh $(AOT_TRAIN)
	./tools/build_standalone.sh --no-build $(STANDALONE_BIN)
	@ln -sf $(STANDALONE_BIN) eui-standalone
	@ln -sf $(STANDALONE_BIN) eux-standalone

test: test-java

test-java: $(JAVA_BIN)
	./$(JAVA_BIN) examples/hello.ex
	./$(JAVA_BIN) examples/sieve.ex
	./$(JAVA_BIN) examples/oe4_features.ex
	./$(JAVA_BIN) tests/t_stdlib_full.ex
	./$(JAVA_BIN) examples/http_demo.ex
	./$(JAVA_BIN) examples/data_sqlite_demo.ex
	./$(JAVA_BIN) examples/01_utf8_textverarbeitung.ex
	./$(JAVA_BIN) examples/02_json_und_schema.ex
	./$(JAVA_BIN) examples/03_xml_xpath_xsd.ex
	./$(JAVA_BIN) examples/04_sqlite_datenbank.ex
	./$(JAVA_BIN) examples/05_rest_api_microservice.ex
	./$(JAVA_BIN) examples/06_postgresql_datenbank.ex
	./$(JAVA_BIN) examples/07_sapui5_webcomponents_demo.ex
	./$(JAVA_BIN) examples/08_vsui_cockpit_demo.ex
	./$(JAVA_BIN) examples/09_excel_und_csv_demo.ex
	./$(JAVA_BIN) examples/10_auth_jwt_und_session_demo.ex
	./$(JAVA_BIN) examples/11_vsui_charts_und_upload_demo.ex
	./$(JAVA_BIN) examples/20_cron_scheduler_demo.ex
	./$(JAVA_BIN) examples/21_esp_praxis_kochbuch.ex
	./$(JAVA_BIN) examples/16_jsondb_schema_indexing_demo.ex
	./$(JAVA_BIN) examples/17_jsondb_relational_demo.ex
	./$(JAVA_BIN) examples/esp_non_html_demo.ex
	./$(JAVA_BIN) tests/t_esp.e
	./$(JAVA_BIN) tests/t_httpd.e
	./$(JAVA_BIN) tests/t_paket_b.e
	./$(JAVA_BIN) tests/t_crud_gen.e
	./$(JAVA_BIN) tests/t_vstui.e
	./$(JAVA_BIN) tests/t_ui5.e
	./$(JAVA_BIN) tests/t_vsui.e
	./$(JAVA_BIN) tests/t_vsui_ext.e
	./$(JAVA_BIN) tests/t_vsui_esp.e
	./$(JAVA_BIN) tests/t_excel_csv.e
	./$(JAVA_BIN) tests/t_auth_session.e
	./$(JAVA_BIN) tests/t_cron_sse.e
	./$(JAVA_BIN) tests/t_java_interop.e
	./$(JAVA_BIN) tests/t_concurrency.ex
	./$(JAVA_BIN) tests/t_bytecode.e
	./$(JAVA_BIN) tests/t_lsp.e
	./$(JAVA_BIN) tests/t_try_catch.e
	./$(JAVA_BIN) tests/t_websocket.e
	./$(JAVA_BIN) tests/t_stacktrace_profile.e
	./$(JAVA_BIN) tests/t_pgsql_embedded.e
	./$(JAVA_BIN) tests/t_crud_v2.e

test-standalone: $(STANDALONE_BIN)
	./$(STANDALONE_BIN) examples/hello.ex
	./$(STANDALONE_BIN) examples/sieve.ex
	./$(STANDALONE_BIN) examples/oe4_features.ex
	./$(STANDALONE_BIN) tests/t_stdlib_full.ex
	./$(STANDALONE_BIN) examples/http_demo.ex
	./$(STANDALONE_BIN) examples/data_sqlite_demo.ex
	./$(STANDALONE_BIN) examples/01_utf8_textverarbeitung.ex
	./$(STANDALONE_BIN) examples/02_json_und_schema.ex
	./$(STANDALONE_BIN) examples/03_xml_xpath_xsd.ex
	./$(STANDALONE_BIN) examples/04_sqlite_datenbank.ex
	./$(STANDALONE_BIN) examples/05_rest_api_microservice.ex
	./$(STANDALONE_BIN) examples/06_postgresql_datenbank.ex
	./$(STANDALONE_BIN) examples/07_sapui5_webcomponents_demo.ex
	./$(STANDALONE_BIN) examples/08_vsui_cockpit_demo.ex
	./$(STANDALONE_BIN) examples/09_excel_und_csv_demo.ex
	./$(STANDALONE_BIN) examples/10_auth_jwt_und_session_demo.ex
	./$(STANDALONE_BIN) examples/11_vsui_charts_und_upload_demo.ex
	./$(STANDALONE_BIN) examples/20_cron_scheduler_demo.ex
	./$(STANDALONE_BIN) examples/21_esp_praxis_kochbuch.ex
	./$(STANDALONE_BIN) examples/16_jsondb_schema_indexing_demo.ex
	./$(STANDALONE_BIN) examples/17_jsondb_relational_demo.ex
	./$(STANDALONE_BIN) examples/esp_non_html_demo.ex
	./$(STANDALONE_BIN) tests/t_esp.e
	./$(STANDALONE_BIN) tests/t_httpd.e
	./$(STANDALONE_BIN) tests/t_paket_b.e
	./$(STANDALONE_BIN) tests/t_crud_gen.e
	./$(STANDALONE_BIN) tests/t_vstui.e
	./$(STANDALONE_BIN) tests/t_ui5.e
	./$(STANDALONE_BIN) tests/t_vsui.e
	./$(STANDALONE_BIN) tests/t_vsui_ext.e
	./$(STANDALONE_BIN) tests/t_vsui_esp.e
	./$(STANDALONE_BIN) tests/t_excel_csv.e
	./$(STANDALONE_BIN) tests/t_auth_session.e
	./$(STANDALONE_BIN) tests/t_cron_sse.e
	./$(STANDALONE_BIN) tests/t_java_interop.e
	./$(STANDALONE_BIN) tests/t_concurrency.ex
	./$(STANDALONE_BIN) tests/t_try_catch.e
	./$(STANDALONE_BIN) tests/t_websocket.e
	./$(STANDALONE_BIN) tests/t_pgsql_embedded.e

website: $(JAVA_BIN)
	./$(JAVA_BIN) tools/build_website.ex

clean:
	rm -rf java/target $(JAVA_JAR) $(JAVA_AOT) $(JAVA_AOT).config eui.jar $(JAVA_BIN) eui-java eux $(HTTPD_BIN) $(STANDALONE_BIN) eui-standalone eux-standalone $(JAVA_RT_JAR) $(JAVA_RT_AOT) $(JAVA_RT_AOT).config euphorix-rt.jar $(JAVA_RT_BIN) runtime eui-rt
