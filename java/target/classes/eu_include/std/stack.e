--****
-- == Stack
--
-- <<LEVELTOC level=2 depth=4>>
--
-- In Euphorix, stacks and queues (FILO / FIFO) are backed directly by the native
-- Java VM ##CollectionsModule## (thread-safe O(1) circular deque with random access),
-- requiring no pseudo-memory layer.
--

namespace stack

include std/error.e

constant
	M_STACK_NEW      = 365,
	M_STACK_FREE     = 366,
	M_STACK_VALID    = 367,
	M_STACK_SIZE     = 368,
	M_STACK_PUSH     = 369,
	M_STACK_POP      = 370,
	M_STACK_AT       = 371,
	M_STACK_PEEK_END = 372,
	M_STACK_SET      = 373,
	M_STACK_SWAP     = 374,
	M_STACK_DUP      = 375,
	M_STACK_CLEAR    = 376

procedure free_stack(atom h)
	machine_proc(M_STACK_FREE, h)
end procedure
constant FREE_STACK_RID = routine_id("free_stack")

--****
-- === Constants
--

--****
-- === Stack types

public constant
	--**  FIFO: like people standing in line: first item in is first item out
	FIFO = 1,
	--**  FILO: like for a stack of plates  : first item in is last item out
	FILO = 2

--****
-- === Types
--

--**
-- A stack handle referencing a VM-managed FIFO or FILO collection.

public type stack(object obj_p)
	if not atom(obj_p) then
		return 0
	end if
	return machine_func(M_STACK_VALID, obj_p)
end type

--****
-- === Routines
--

--**
-- creates a new stack.
--
-- Parameters:
--		# ##typ## : an integer, defining the semantics of the stack (##FIFO## or ##FILO##).
--                  The default is ##FILO##.
--
-- Returns:
--		An empty **stack**. Resources can be released explicitly via [[:delete]].
--
-- See Also:
-- [[:is_empty]]

public function new(integer typ = FILO)
	if typ != FIFO and typ != FILO then
		error:crash("stack:new() expects FIFO (%d) or FILO (%d), got %d", {FIFO, FILO, typ})
	end if
	atom h = machine_func(M_STACK_NEW, typ)
	return delete_routine(h, FREE_STACK_RID)
end function

--**
-- determines whether a stack is empty.
--
-- Parameters:
--		# ##sk## : the stack being queried.
--
-- Returns:
--		An **integer**, 1 if the stack is empty, else 0.
--
-- See Also:
-- [[:size]]

public function is_empty(stack sk)
	return machine_func(M_STACK_SIZE, sk) = 0
end function

--**
-- returns how many elements a stack has.
--
-- Parameters:
--		# ##sk## : the stack being queried.
--
-- Returns:
--		An **integer**, the number of elements in ##sk##.

public function size(stack sk)
	return machine_func(M_STACK_SIZE, sk)
end function

--**
-- fetches a value from the stack without removing it from the stack.
--
-- Parameters:
--   # ##sk## : the stack being queried
--   # ##idx## : an integer, the place to inspect. The default is 1 (top item).
--
-- Returns:
--   An **object**, the ##idx##-th item of the stack.
--
-- Comments:
--   * For ##FIFO## stacks (queues), the top item is the oldest item in the stack.
--   * For ##FILO## stacks, the top item is the newest item in the stack.
--   * ##idx## can be less than 1, in which case it refers relative to the end item.
--     Thus, 0 stands for the end element.
--
-- See Also:
-- [[:size]], [[:top]], [[:peek_top]], [[:peek_end]]
--

public function at(stack sk, integer idx = 1)
	sequence res = machine_func(M_STACK_AT, {sk, idx})
	if res[1] = 0 then
		error:crash("stack index (%d) out of bounds for at()", idx)
	end if
	return res[2]
end function

--**
-- adds something to a stack.
--
-- Parameters:
--		# ##sk## : the stack to augment
--		# ##value## : an object, the value to push.
--
-- Comments:
-- ##value## appears at the end of ##FIFO## stacks and the top of ##FILO## stacks.
-- The size of the stack increases by one.
--
-- See Also:
--   [[:pop]], [[:top]]
--

public procedure push(stack sk, object value)
	machine_proc(M_STACK_PUSH, {sk, value})
end procedure

--**
-- retrieves the top element on a stack.
--
-- Parameters:
--		# ##sk## : the stack to inspect.
--
-- Returns:
--		An **object**, the top element on a stack.
--
-- Comments:
-- This call is equivalent to ##at(sk, 1)##.
--
-- See Also:
--   [[:at]], [[:pop]], [[:peek_top]], [[:last]]
--

public function top(stack sk)
	sequence res = machine_func(M_STACK_AT, {sk, 1})
	if res[1] = 0 then
		error:crash("stack is empty so there is no top()", {})
	end if
	return res[2]
end function

--**
-- retrieves the end element on a stack.
--
-- Parameters:
--		# ##sk## : the stack to inspect.
--
-- Returns:
--		An **object**, the end element on a stack.
--
-- Comments:
-- This call is equivalent to ##at(sk, 0)##.
--
-- See Also:
-- [[:at]], [[:pop]], [[:peek_end]], [[:top]]

public function last(stack sk)
	sequence res = machine_func(M_STACK_AT, {sk, 0})
	if res[1] = 0 then
		error:crash("stack is empty so there is no last()", {})
	end if
	return res[2]
end function

--**
-- removes an object from a stack.
--
-- Parameters:
--		# ##sk## : the stack to pop
--      # ##idx## : integer. The n-th item to pick from the stack. The default is 1.
--
-- Returns:
--   An **item**, from the stack, which is also removed from the stack.
--
-- See Also:
-- [[:push]], [[:top]], [[:is_empty]]

public function pop(stack sk, integer idx = 1)
	sequence res = machine_func(M_STACK_POP, {sk, idx})
	if res[1] = 0 then
		if res[2] = -1 then
			error:crash("stack is empty, cannot pop")
		else
			error:crash("stack idx (%d) out of bounds in pop()", {idx})
		end if
	end if
	return res[2]
end function

--**
-- gets an object, relative to the top, from a stack.
--
-- Parameters:
--		# ##sk## : the stack to get from.
--      # ##idx## : integer. The n-th item to get from the stack. The default is 1.
--
-- Returns:
--   An **item**, from the stack, which is **not** removed from the stack.
--
-- See Also:
-- [[:pop]], [[:top]], [[:is_empty]], [[:size]], [[:peek_end]]

public function peek_top(stack sk, integer idx = 1)
	if idx < 1 then
		if size(sk) = 0 then
			error:crash("stack is empty, cannot peek_top")
		else
			error:crash("stack idx (%d) out of bounds in peek_top()", {idx})
		end if
	end if
	sequence res = machine_func(M_STACK_AT, {sk, idx})
	if res[1] = 0 then
		if res[2] = -1 then
			error:crash("stack is empty, cannot peek_top")
		else
			error:crash("stack idx (%d) out of bounds in peek_top()", {idx})
		end if
	end if
	return res[2]
end function

--**
-- gets an object, relative to the end, from a stack.
--
-- Parameters:
--		# ##sk## : the stack to get from.
--      # ##idx## : integer. The n-th item from the end to get from the stack. The default is 1.
--
-- Returns:
--   An **item**, from the stack, which is **not** removed from the stack.
--
-- See Also:
-- [[:pop]], [[:top]], [[:is_empty]], [[:size]], [[:peek_top]]

public function peek_end(stack sk, integer idx = 1)
	sequence res = machine_func(M_STACK_PEEK_END, {sk, idx})
	if res[1] = 0 then
		if res[2] = -1 then
			error:crash("stack is empty, cannot peek_end")
		else
			error:crash("stack idx (%d) out of bounds in peek_end()", {idx})
		end if
	end if
	return res[2]
end function

--**
-- swaps the top two elements of a stack.
--
-- Parameters:
--		# ##sk## : the stack to swap.
--
-- Errors:
-- If the stack has less than two elements, an error occurs.
--

public procedure swap(stack sk)
	if not machine_func(M_STACK_SWAP, sk) then
		error:crash("swap() needs at least 2 items in the stack", {})
	end if
end procedure

--**
-- repeats the top element of a stack.
--
-- Parameters:
--		# ##sk## : the stack.
--
-- Errors:
--   If the stack has no elements, an error occurs.
--

public procedure dup(stack sk)
	if not machine_func(M_STACK_DUP, sk) then
		error:crash("dup() needs at least one item in the stack", {})
	end if
end procedure

--**
-- updates a value on the stack.
--
-- Parameters:
--   # ##sk## : the stack being queried
--   # ##val## : an object, the value to place on the stack
--   # ##idx## : an integer, the place to inspect. The default is 1 (the top item)
--
-- See Also:
-- [[:size]], [[:top]]
--

public procedure set(stack sk, object val, integer idx = 1)
	if not machine_func(M_STACK_SET, {sk, val, idx}) then
		error:crash("stack index (%d) out of bounds for set()", idx)
	end if
end procedure

--**
-- wipes out a stack.
--
-- Parameters:
--   # ##sk## : the stack to clear.
--
-- See Also:
--   [[:new]], [[:is_empty]]
--

public procedure clear(stack sk)
	machine_proc(M_STACK_CLEAR, sk)
end procedure
