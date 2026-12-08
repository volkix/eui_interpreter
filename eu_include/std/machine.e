--****
-- == Machine Level Access
--
-- <<LEVELTOC level=2 depth=4>>
--
-- Low-level memory buffer allocation and string/pointer helpers for the
-- 64-bit Euphorix JVM runtime (powered by `M_ALLOC`/`M_FREE` and built-in
-- `peek`/`poke` operations).
--

namespace machine

include std/error.e
include std/types.e

constant
	M_ALLOC  = 16,
	M_FREE   = 17,
	MAX_ADDR = power(2, 48) - 1

--**
-- The number of bytes required to hold a 64-bit address/pointer.
public constant ADDRESS_LENGTH = 8

--**
-- Memory page length in bytes.
public constant PAGE_SIZE = 4096

integer FREE_RID
integer FREE_ARRAY_RID

--****
-- === Types

--**
-- Positive integer (>= 1).
export type positive_int(object x)
	if not integer(x) then
		return 0
	end if
	return x >= 1
end type

--**
-- Valid non-null 64-bit memory address.
public type machine_addr(object a)
	if not atom(a) then
		return 0
	end if
	if not integer(a) then
		if floor(a) != a then
			return 0
		end if
	end if
	return a > 0 and a <= MAX_ADDR
end type

--**
-- An address returned from ##allocate## or the value 0.
public type std_library_address(object addr)
	return atom(addr)
end type

--**
-- Checks whether an address is page-aligned.
public type page_aligned_address(object a)
	if not atom(a) then
		return 0
	end if
	return remainder(a, PAGE_SIZE) = 0
end type

procedure deallocate(atom addr)
	eu:machine_proc(M_FREE, addr)
end procedure

--****
-- === Memory Allocation

--**
-- Allocate a contiguous block of memory.
--
-- Parameters:
--   # ##n## : a positive integer, the size of the requested block in bytes.
--   # ##cleanup## : an integer, if non-zero, then the returned pointer will be
--     automatically freed when its reference count drops to zero or via [[:delete]].
--
-- Returns:
--   An **atom**, the address of the allocated memory or 0 if allocation failed.
public function allocate(positive_int n, types:boolean cleanup = 0)
	atom addr = eu:machine_func(M_ALLOC, n)
	if cleanup and addr != 0 then
		addr = delete_routine(addr, FREE_RID)
	end if
	return addr
end function

--**
-- Allocate a contiguous block of data memory.
-- Alias for [[:allocate]].
public function allocate_data(positive_int n, types:boolean cleanup = 0)
	return allocate(n, cleanup)
end function

--**
-- Allocate a C-style null-terminated string in memory.
--
-- Parameters:
--   # ##s## : a sequence, the string to store in memory.
--   # ##cleanup## : an integer, if non-zero, automatically freed on cleanup.
--
-- Returns:
--   An **atom**, the address of the allocated string, or 0 on failure.
public function allocate_string(sequence s, types:boolean cleanup = 0)
	atom mem = allocate(length(s) + 1)
	if mem then
		poke(mem, s)
		poke(mem + length(s), 0)
		if cleanup then
			mem = delete_routine(mem, FREE_RID)
		end if
	end if
	return mem
end function

--**
-- Create a C-style null-terminated UTF-16 (2-byte) string in memory.
--
-- Parameters:
--   # ##s## : a sequence of 16-bit code units.
--   # ##cleanup## : an integer, if non-zero, automatically freed on cleanup.
--
-- Returns:
--   An **atom**, the address of the allocated string, or 0 on failure.
public function allocate_wstring(sequence s, types:boolean cleanup = 0)
	atom mem = allocate(2 * (length(s) + 1))
	if mem then
		poke2(mem, s)
		poke2(mem + length(s) * 2, 0)
		if cleanup then
			mem = delete_routine(mem, FREE_RID)
		end if
	end if
	return mem
end function

--**
-- Allocate a NULL-terminated pointer array.
--
-- Parameters:
--   # ##pointers## : a sequence of pointers to add to the pointer array.
--   # ##cleanup## : an integer, if non-zero, automatically freed on cleanup.
public function allocate_pointer_array(sequence pointers, types:boolean cleanup = 0)
	integer len = length(pointers) * ADDRESS_LENGTH
	atom pList = allocate(len + ADDRESS_LENGTH)
	poke_pointer(pList, pointers)
	poke_pointer(pList + len, 0)
	if cleanup then
		return delete_routine(pList, FREE_ARRAY_RID)
	end if
	return pList
end function

--**
-- Free a NULL-terminated pointer array allocated by [[:allocate_pointer_array]].
public procedure free_pointer_array(atom pointers_array)
	atom saved = pointers_array
	atom ptr

	while ptr with entry do
		deallocate(ptr)
		pointers_array += ADDRESS_LENGTH
	entry
		ptr = peek_pointer(pointers_array)
	end while

	free(saved)
end procedure
FREE_ARRAY_RID = routine_id("free_pointer_array")

--**
-- Allocate a NULL-terminated array of strings in memory.
public function allocate_string_pointer_array(object string_list, types:boolean cleanup = 0)
	for i = 1 to length(string_list) do
		string_list[i] = allocate_string(string_list[i])
	end for

	if cleanup then
		return delete_routine(allocate_pointer_array(string_list), FREE_ARRAY_RID)
	else
		return allocate_pointer_array(string_list)
	end if
end function

--****
-- === String Helpers

--**
-- Read a null-terminated 2-byte (UTF-16) string from memory.
public function peek_wstring(atom addr)
	atom ptr = addr
	while peek2u(ptr) do
		ptr += 2
	end while
	return peek2u({addr, (ptr - addr) / 2})
end function

--**
-- Store a null-terminated ASCII/UTF-8 string into an already allocated buffer.
--
-- Returns:
--   The address of the null terminator, or 0 if the buffer is invalid/too small.
public function poke_string(atom buffaddr, integer buffsize, sequence s)
	if buffaddr <= 0 then
		return 0
	end if
	if not types:string(s) then
		return 0
	end if
	if buffsize <= length(s) then
		return 0
	end if

	poke(buffaddr, s)
	buffaddr += length(s)
	poke(buffaddr, 0)
	return buffaddr
end function

--**
-- Store a null-terminated 2-byte (UTF-16) string into an already allocated buffer.
--
-- Returns:
--   The address of the null terminator, or 0 if the buffer is invalid/too small.
public function poke_wstring(atom buffaddr, integer buffsize, sequence s)
	if buffaddr <= 0 then
		return 0
	end if
	if buffsize <= 2 * length(s) then
		return 0
	end if

	poke2(buffaddr, s)
	buffaddr += 2 * length(s)
	poke2(buffaddr, 0)
	return buffaddr
end function

--****
-- === Memory Disposal

--**
-- Frees up a previously allocated block (or sequence of blocks) of memory.
-- A zero address is safely ignored.
public procedure free(object addr)
	if types:number_array(addr) then
		if types:ascii_string(addr) then
			error:crash("free(\"%s\") is not a valid address", {addr})
		end if
		for i = 1 to length(addr) do
			deallocate(addr[i])
		end for
		return
	elsif sequence(addr) then
		error:crash("free() called with nested sequence")
	end if

	if addr = 0 then
		return
	end if

	deallocate(addr)
end procedure
FREE_RID = routine_id("free")
