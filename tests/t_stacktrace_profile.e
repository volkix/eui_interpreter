-- Testsuite: VM Stacktraces, Profiler (--profile), trace/warning, CSRF & Parallel Test Runner (--test)
include std/unittest.e
include std/io.e as io
include std/filesys.e as fs
include std/pipeio.e as pipeio
include std/esp.e as esp

function run_capture(sequence cmd)
    object p = pipeio:exec(cmd, pipeio:create())
    if atom(p) then
        return ""
    end if
    sequence out = ""
    while 1 do
        object chunk = pipeio:read(p[pipeio:STDOUT], 4096)
        if atom(chunk) or length(chunk) = 0 then
            exit
        end if
        out &= chunk
    end while
    integer status = pipeio:kill(p)
    return out
end function

-- 1. Vollständiger Stacktrace mit Call-Chain, Dateiname & Quellzeile
sequence crash_script = "/tmp/euphorix_test_stacktrace.ex"
integer wr1 = io:write_file(crash_script,
    "function inner_fail(integer x)\n" &
    "    return 100 / x\n" &
    "end function\n" &
    "function middle_call()\n" &
    "    return inner_fail(0)\n" &
    "end function\n" &
    "atom r = middle_call()\n"
)
sequence st_out = run_capture("./euphorix " & crash_script & " 2>&1")
test_true("Stacktrace contains header", match("Division durch 0", st_out) > 0)
test_true("Stacktrace contains Stacktrace section", match("Stacktrace:", st_out) > 0)
test_true("Stacktrace contains inner_fail frame", match("at inner_fail", st_out) > 0)
test_true("Stacktrace contains middle_call frame", match("at middle_call", st_out) > 0)
test_true("Stacktrace contains <main> frame", match("at <main>", st_out) > 0)
test_true("Stacktrace contains filename", match("euphorix_test_stacktrace.ex", st_out) > 0)
test_true("Stacktrace contains source snippet", match("return 100 / x", st_out) > 0)
integer rm1 = fs:delete_file(crash_script)

-- 2. VM-Profiler (--profile)
sequence prof_script = "/tmp/euphorix_test_profile.ex"
integer wr2 = io:write_file(prof_script,
    "function work_hot(integer n)\n" &
    "    integer s = 0\n" &
    "    for i = 1 to n do s += i end for\n" &
    "    return s\n" &
    "end function\n" &
    "integer total = 0\n" &
    "for k = 1 to 20 do total += work_hot(500) end for\n" &
    "printf(1, \"SUM=%d\\n\", {total})\n"
)
sequence prof_out = run_capture("./euphorix --profile " & prof_script & " 2>&1")
test_true("Profiler ran script correctly", match("SUM=2505000", prof_out) > 0)
test_true("Profiler printed report header", match("Euphorix VM Profiler Report", prof_out) > 0)
test_true("Profiler recorded work_hot", match("work_hot", prof_out) > 0)
test_true("Profiler recorded 20 calls", match("20", prof_out) > 0)
integer rm2 = fs:delete_file(prof_script)

-- 3. warning() & trace() & profile() builtins
sequence wt_script = "/tmp/euphorix_test_wt.ex"
integer wr3 = io:write_file(wt_script,
    "procedure demo_fn() end procedure\n" &
    "warning(\"Test-Warnung aktiv\")\n" &
    "trace(1)\n" &
    "demo_fn()\n" &
    "trace(0)\n"
)
sequence wt_out = run_capture("./euphorix " & wt_script & " 2>&1")
test_true("warning() prints [WARNUNG]", match("[WARNUNG] Test-Warnung aktiv", wt_out) > 0)
test_true("trace(1) prints [TRACE] -> demo_fn", match("[TRACE] -> demo_fn", wt_out) > 0)
integer rm3 = fs:delete_file(wt_script)

-- 4. ESP CSRF-Schutz (esp:csrf_token / csrf_field / verify_csrf)
sequence secret = "super-geheimer-csrf-schluessel-2026"
sequence tok = esp:csrf_token(secret, "sess_42", 3600)
test_true("esp:csrf_token non-empty", length(tok) > 20)
test_equal("esp:verify_csrf valid token", 1, esp:verify_csrf(tok, secret, "sess_42"))
test_equal("esp:verify_csrf wrong session rejected", 0, esp:verify_csrf(tok, secret, "sess_99"))
test_equal("esp:verify_csrf wrong secret rejected", 0, esp:verify_csrf(tok, "wrong-secret", "sess_42"))
test_equal("esp:verify_csrf empty token rejected", 0, esp:verify_csrf("", secret, "sess_42"))
sequence field_html = esp:csrf_field(tok)
test_true("esp:csrf_field generates hidden input", match("name=\"_csrf\"", field_html) > 0 and match(tok, field_html) > 0)

-- 5. Built-in Parallel Test Runner (--test + --junit)
sequence junit_file = "/tmp/euphorix_test_runner_junit.xml"
integer rmj0 = fs:delete_file(junit_file)
sequence tr_out = run_capture("./euphorix --test --jobs 2 --junit " & junit_file & " tests/t_try_catch.e 2>&1")
test_true("--test runner header", match("Euphorix Parallel Test Runner", tr_out) > 0)
test_true("--test runner passed t_try_catch.e", match("[PASS]", tr_out) > 0)
test_true("--test runner wrote JUnit XML", fs:file_exists(junit_file))
object jxml = io:read_file(junit_file)
test_true("JUnit XML contains testsuite", sequence(jxml) and match("<testsuite", jxml) > 0)
integer rmj1 = fs:delete_file(junit_file)

test_report()
