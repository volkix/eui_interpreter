-- Testsuite: Strukturierte Fehlerbehandlung (try / catch / finally / throw)
include std/unittest.e

-- 1. Einfaches throw + catch
sequence caught = ""
try
    throw("Boom!")
catch err
    caught = err
end try
test_equal("try/catch string throw", "Boom!", caught)

-- 2. Sequenz-Objekt werfen + catch(e)
object caught_obj = 0
try
    throw({"ERR_DB", "Verbindung getrennt", 503})
catch (e)
    caught_obj = e
end try
test_equal("try/catch sequence throw", {"ERR_DB", "Verbindung getrennt", 503}, caught_obj)

-- 3. Bare catch (ohne Variable)
integer bare_hit = 0
try
    throw(42)
catch
    bare_hit = 1
end try
test_equal("bare catch without variable", 1, bare_hit)

-- 4. finally läuft immer (ohne Fehler)
sequence trace_log = {}
try
    trace_log = append(trace_log, "try")
catch err
    trace_log = append(trace_log, "catch")
finally
    trace_log = append(trace_log, "finally")
end try
test_equal("try/finally normal flow", {"try", "finally"}, trace_log)

-- 5. finally läuft immer (mit Fehler)
trace_log = {}
try
    trace_log = append(trace_log, "try")
    throw("fail")
    trace_log = append(trace_log, "unreachable")
catch err
    trace_log = append(trace_log, "catch:" & err)
finally
    trace_log = append(trace_log, "finally")
end try
test_equal("try/catch/finally error flow", {"try", "catch:fail", "finally"}, trace_log)

-- 6. try/finally ohne catch (propagiert Fehler nach finally weiter)
trace_log = {}
try
    try
        trace_log = append(trace_log, "inner_try")
        throw("rethrow_me")
    finally
        trace_log = append(trace_log, "inner_finally")
    end try
catch outer_e
    trace_log = append(trace_log, "outer_catch:" & outer_e)
end try
test_equal("try/finally propagates exception", {"inner_try", "inner_finally", "outer_catch:rethrow_me"}, trace_log)

-- 7. return innerhalb try führt finally aus!
sequence ret_log = {}
function fn_with_finally(integer should_throw)
    try
        ret_log = append(ret_log, "in_try")
        if should_throw then
            throw("err_in_fn")
        end if
        return 123
    catch e
        ret_log = append(ret_log, "in_catch:" & e)
        return 456
    finally
        ret_log = append(ret_log, "in_finally")
    end try
    return 999
end function

test_equal("return inside try returns value", 123, fn_with_finally(0))
test_equal("return inside try ran finally", {"in_try", "in_finally"}, ret_log)

ret_log = {}
test_equal("return inside catch returns value", 456, fn_with_finally(1))
test_equal("return inside catch ran finally", {"in_try", "in_catch:err_in_fn", "in_finally"}, ret_log)

-- 8. Laufzeitfehler abfangen (Division durch 0 & Index out of bounds)
integer caught_div0 = 0
try
    atom x = 10 / 0
catch e
    if sequence(e) and match("Division durch 0", e) > 0 then
        caught_div0 = 1
    end if
end try
test_equal("catch VM division by zero", 1, caught_div0)

integer caught_oob = 0
try
    sequence s = {1, 2, 3}
    integer bad = s[99]
catch e
    if sequence(e) and match("subscript out of bounds", e) > 0 then
        caught_oob = 1
    end if
end try
test_equal("catch VM subscript out of bounds", 1, caught_oob)

-- 9. Exception über mehrere Aufruf-Ebenen hinweg fangen
function level3()
    throw("deep_error")
    return 0
end function

function level2()
    return level3()
end function

function level1()
    return level2()
end function

sequence deep_caught = ""
try
    object r = level1()
catch e
    deep_caught = e
end try
test_equal("catch exception across call stack", "deep_error", deep_caught)

-- 10. exit aus Schleife innerhalb eines try-Blocks räumt Handler sauber auf
integer loop_sum = 0
for i = 1 to 10 do
    try
        if i = 5 then
            exit
        end if
        loop_sum += i
    catch e
        loop_sum = -999
    end try
end for
test_equal("exit from loop inside try", 10, loop_sum)

-- Prüfen, dass nach loop-exit kein veralteter try-Handler mehr aktiv ist
sequence after_loop = ""
try
    throw("clean")
catch e
    after_loop = e
end try
test_equal("try handler stack clean after loop exit", "clean", after_loop)

test_report()
