--****
-- == Map (Hash Table)
--
-- <<LEVELTOC level=2 depth=4>>
--
-- A **map** is a special array, often called an associative array or dictionary;
-- in a map the data **values** (any Euphoria object) are indexed by **keys** (also any Euphoria object).
--
-- In Euphorix, maps are backed directly by the native Java VM ##CollectionsModule##
-- (thread-safe ##LinkedHashMap## with O(1) lookup and deterministic insertion order),
-- requiring no pseudo-memory layer.
--
-- When programming think in terms of //key:value// pairs.
-- For example we can code things like this~:
-- <eucode>
--    custrec = new() -- Create a new map
--    put(custrec, "Name", "Joe Blow")
--    put(custrec, "Address", "555 High Street")
--    put(custrec, "Phone", 555675632)
-- </eucode>
-- This creates three elements in the map, and they are indexed by ##"Name"##,
-- ##"Address"## and ##"Phone"##, meaning that to get the data associated with those
-- keys we can code~:
-- <eucode>
--    object data = get(custrec, "Phone")
--    -- data now set to 555675632
-- </eucode>
--
-- Note that //only one instance of a given key// can exist in a given map, meaning
-- for example, we could not have two separate ##"Name"## values in the above ##custrec##
-- map.
--
-- Maps automatically grow to accommodate all the elements placed into it.
--

namespace map

include std/hash.e
include std/datetime.e
include std/error.e
include std/get.e
include std/io.e
include std/pretty.e
include std/search.e
include std/serialize.e
include std/sort.e
include std/text.e
include std/types.e
include euphoria/info.e

constant
	M_MAP_NEW    = 350,
	M_MAP_FREE   = 351,
	M_MAP_VALID  = 352,
	M_MAP_HAS    = 353,
	M_MAP_GET    = 354,
	M_MAP_PUT    = 355,
	M_MAP_REMOVE = 356,
	M_MAP_CLEAR  = 357,
	M_MAP_SIZE   = 358,
	M_MAP_KEYS   = 359,
	M_MAP_VALUES = 360,
	M_MAP_PAIRS  = 361,
	M_MAP_CLONE  = 362,
	M_MAP_REHASH = 363,
	M_MAP_STATS  = 364

constant DEFAULT_SIZE = 8

procedure free_map(atom h)
	machine_proc(M_MAP_FREE, h)
end procedure
constant FREE_MAP_RID = routine_id("free_map")

--****
-- === Operation Codes for Put

public enum
	PUT,
	ADD,
	SUBTRACT,
	MULTIPLY,
	DIVIDE,
	APPEND,
	CONCAT,
	LEAVE

--****
-- === Types
--

--**
-- defines the datatype 'map'.
--
-- Comments:
-- Used when declaring a map variable.
--
-- Example 1:
--   <eucode>
--   map SymbolTable = new() -- Create a new map to hold the symbol table.
--   </eucode>

public type map( object m )
	if not atom( m ) then
		return 0
	end if
	return machine_func( M_MAP_VALID, m )
end type

--****
-- === Routines
--

--**
-- calculates a Hashing value from the supplied data.
--
-- Parameters:
--   # ##key_p## : The data for which you want a hash value calculated.
--   # ##max_hash_p## : The returned value will be no larger than this value.
--
-- Returns:
--   An **integer**, the value of which depends only on the supplied data.
--
-- Example 1:
--   <eucode>
--   integer h1
--   -- calculate a hash value and ensure it will be a value from 1 to 4097.
--   h1 = calc_hash( symbol_name, 4097 )
--   </eucode>
--

public function calc_hash(object key_p, integer max_hash_p)
	integer ret_

	ret_ = eu:hash(key_p, stdhash:HSIEH30)
	return remainder(ret_, max_hash_p) + 1 -- 1-based
end function

--**
-- deprecated.
--
-- Parameters:
-- # ##new_value_p## : unused
--
-- Returns:
-- Zero.
--
public function threshold(integer new_value_p = 0)
	return 0
end function

--**
-- deprecated.
--
-- Parameters:
-- # ##the_map_p## : A map
--
-- Returns:
-- Zero.
--
public function type_of(map the_map_p)
	return 0
end function

--**
-- changes the capacity of a map.
--
-- Parameters:
--   # ##the_map_p## : the map to resize
--   # ##requested_size_p## : a lower limit for the new size.
--
-- Comments:
-- If ##requested_size_p## is not greater than zero, a new capacity is automatically derived from the current size.
--
-- See Also:
--		[[:statistics]], [[:optimize]]

public procedure rehash( map the_map_p, integer requested_size_p = 0 )
	machine_proc( M_MAP_REHASH, { the_map_p, requested_size_p } )
end procedure

--**
-- creates a new map data structure.
--
-- Parameters:
--		# ##initial_size_p## : An estimate of how many initial elements will be stored
--   in the map.
--
-- Returns:
--		An empty **map**.
--
-- Comments:
--   A new object of type map is created. The resources allocated for the map can
--   be released explicitly by passing it to [[:delete]].
--
-- Example 1:
--   <eucode>
--   map m = new()  -- m is now an empty map
--   delete( m )    -- the resources for the map are released
--   </eucode>

public function new( integer initial_size_p = DEFAULT_SIZE )
	atom h = machine_func( M_MAP_NEW, initial_size_p )
	return delete_routine( h, FREE_MAP_RID )
end function

--**
-- returns either the supplied map or a new map.
--
-- Parameters:
--      # ##the_map_p## : An object, that could be an existing map
--		# ##initial_size_p## : An estimate of how many initial elements will be stored
--   in a new map.
--
-- Returns:
-- A **map**,
--		If ##the_map_p## is an existing map then it is returned otherwise this
--      returns a new empty **map**.
--
-- Example 1:
--   <eucode>
--   map m = new_extra( foo() ) -- If foo() returns a map it is used, otherwise
--                              -- a new map is created.
--   </eucode>
--

public function new_extra(object the_map_p, integer initial_size_p = 8)
	if map(the_map_p) then
		return the_map_p
	else
		return new(initial_size_p)
	end if
end function

--**
-- compares two maps to test equality.
--
-- Parameters:
--		# ##map_1_p## : A map
--		# ##map_2_p## : A map
--      # ##scope_p## : An integer that specifies what to compare.
--        ** 'k' or 'K' to only compare keys.
--        ** 'v' or 'V' to only compare values.
--        ** 'd' or 'D' to compare both keys and values. This is the default.
--
-- Returns:
--   An **integer**,
--   * -1 if they are not equal.
--   * 0 if they are literally the same map.
--   * 1 if they contain the same keys and/or values.
--
-- Example 1:
--   <eucode>
--   map map_1_p = foo()
--   map map_2_p = bar()
--   if compare(map_1_p, map_2_p, 'k') >= 0 then
--        ... -- two maps have the same keys
--   </eucode>
--

public function compare(map map_1_p, map map_2_p, integer scope_p = 'd')
	sequence data_set_1_
	sequence data_set_2_

	if map_1_p = map_2_p then
		return 0
	end if

	switch scope_p do
		case 'v', 'V' then
			data_set_1_ = stdsort:sort(values(map_1_p))
			data_set_2_ = stdsort:sort(values(map_2_p))

		case 'k', 'K' then
			data_set_1_ = keys(map_1_p, 1)
			data_set_2_ = keys(map_2_p, 1)

		case else
			data_set_1_ = pairs(map_1_p, 1)
			data_set_2_ = pairs(map_2_p, 1)

	end switch

	if equal(data_set_1_, data_set_2_) then
		return 1
	end if

	return -1
end function

--**
-- checks whether map has a given key.
--
-- Parameters:
-- 		# ##the_map_p## : the map to inspect
--		# ##key## : an object to be looked up
--
-- Returns:
--		An **integer**, 0 if not present, 1 if present.
--
-- Example 1:
--   <eucode>
--   map the_map_p
--   the_map_p = new()
--   put(the_map_p, "name", "John")
--   ? has(the_map_p, "name") -- 1
--   ? has(the_map_p, "age")  -- 0
--   </eucode>
--
-- See Also:
--   [[:get]]
--

public function has( map the_map_p, object key )
	return machine_func( M_MAP_HAS, { the_map_p, key } )
end function

--**
-- retrieves the value associated to a key in a map.
--
-- Parameters:
--		# ##the_map_p## : the map to inspect
--		# ##key## : an object, the key being looked up
--		# ##default## : an object, a default value returned if ##key## is not found.
--                         The default is 0.
--
-- Returns:
--		An **object**, the value that corresponds to ##key## in ##the_map_p##.
--      If ##key## is not in ##the_map_p##, ##default## is returned instead.
--
-- Example 1:
--   <eucode>
--   map ages
--   ages = new()
--   put(ages, "Andy", 12)
--   put(ages, "Budi", 13)
--
--   integer age
--   age = get(ages, "Budi", -1)
--   if age = -1 then
--       puts(1, "Age unknown")
--   else
--       printf(1, "The age is %d", age)
--   end if
--   </eucode>
--
-- See Also:
--   [[:has]]
--

public function get( map the_map_p, object key, object default = 0 )
	return machine_func( M_MAP_GET, { the_map_p, key, default } )
end function

--**
-- returns the value given a nested key.
--
-- Comments:
-- Returns the value that corresponds to the object ##the_keys_p## in the nested map
-- the_map_p. ##the_keys_p## is a sequence of keys. If any key is not in the map, the
-- object default_value_p is returned instead.
--

public function nested_get( map the_map_p, sequence the_keys_p, object default_value_p = 0)
	for i = 1 to length( the_keys_p ) - 1 do
		object val_ = get( the_map_p, the_keys_p[1], 0 )

		if not map( val_ ) then
			-- not a map
			return default_value_p
		else
			the_map_p = val_
			the_keys_p = the_keys_p[2..$]
		end if
	end for

	return get( the_map_p, the_keys_p[1], default_value_p )
end function

--**
-- adds or updates an entry on a map.
--
-- Parameters:
--		# ##the_map_p## : the map where an entry is being added or updated
--		# ##key## : an object, the key to look up
--		# ##val## : an object, the value to add, or to use for updating.
--		# ##op## : an integer, indicating what is to be done with ##val##. Defaults to PUT.
--		# ##deprecated## : Deprecated. This parameter defaults to zero and is not used.
--
-- Comments:
-- * The operation parameter can be used to modify the existing value. Valid operations are:
--
-- ** ##PUT## ~-- This is the default, and it replaces any value in there already
-- ** ##ADD## ~-- Equivalent to using the += operator
-- ** ##SUBTRACT## ~-- Equivalent to using the -= operator
-- ** ##MULTIPLY## ~-- Equivalent to using the *= operator
-- ** ##DIVIDE## ~-- Equivalent to using the /= operator
-- ** ##APPEND## ~-- Appends the value to the existing data
-- ** ##CONCAT## ~-- Equivalent to using the &= operator
-- ** ##LEAVE## ~-- If it already exists, the current value is left unchanged
--               otherwise the new value is added to the map.
--
-- Example 1:
--   <eucode>
--   map ages
--   ages = new()
--   put(ages, "Andy", 12)
--   put(ages, "Budi", 13)
--   put(ages, "Budi", 14)
--
--   -- ages now contains 2 entries: "Andy" => 12, "Budi" => 14
--   </eucode>
--
-- See Also:
--		[[:remove]], [[:has]], [[:nested_put]]
--

public procedure put( map the_map_p, object key, object val, object op = PUT, object deprecated = 0 )
	if equal( op, PUT ) then
		machine_proc( M_MAP_PUT, { the_map_p, key, val } )
		return
	end if

	integer exists = machine_func( M_MAP_HAS, { the_map_p, key } )
	object old_val = 0
	if exists then
		old_val = machine_func( M_MAP_GET, { the_map_p, key, 0 } )
	end if

	switch op do
		case ADD then
			if not exists then
				machine_proc( M_MAP_PUT, { the_map_p, key, val } )
			else
				machine_proc( M_MAP_PUT, { the_map_p, key, val + old_val } )
			end if

		case SUBTRACT then
			if not exists then
				machine_proc( M_MAP_PUT, { the_map_p, key, val } )
			else
				machine_proc( M_MAP_PUT, { the_map_p, key, old_val - val } )
			end if

		case MULTIPLY then
			if not exists then
				error:crash("Inappropriate initial operation given to map.e:put()")
			else
				machine_proc( M_MAP_PUT, { the_map_p, key, val * old_val } )
			end if

		case DIVIDE then
			if not exists then
				error:crash("Inappropriate initial operation given to map.e:put()")
			else
				machine_proc( M_MAP_PUT, { the_map_p, key, old_val / val } )
			end if

		case APPEND then
			if not exists then
				machine_proc( M_MAP_PUT, { the_map_p, key, { val } } )
			else
				machine_proc( M_MAP_PUT, { the_map_p, key, append( old_val, val ) } )
			end if

		case CONCAT then
			if not exists then
				machine_proc( M_MAP_PUT, { the_map_p, key, val } )
			else
				machine_proc( M_MAP_PUT, { the_map_p, key, old_val & val } )
			end if

		case LEAVE then
			if not exists then
				machine_proc( M_MAP_PUT, { the_map_p, key, val } )
			end if

		case else
			error:crash("Unknown operation given to map.e:put()")
	end switch
end procedure

--**
-- adds or updates an entry on a nested map.
--
-- Parameters:
--		# ##the_map_p## : the map where an entry is being added or updated
--		# ##the_keys_p## : a sequence of keys for the nested maps
--		# ##the_value_p## : an object, the value to add, or to use for updating.
--		# ##operation_p## : an integer, indicating what is to be done with ##the_value_p##. Defaults to PUT.
--		# ##deprecated_trigger_p## : Deprecated. This parameter defaults to zero and is not used.
--
-- Example 1:
-- <eucode>
-- map city_population
-- city_population = new()
-- nested_put(city_population, {"United States", "California", "Los Angeles"},
--     3819951 )
-- nested_put(city_population, {"Canada",        "Ontario",    "Toronto"},
--     2503281 )
-- </eucode>
--
-- See Also:
--   [[:put]]
--

public procedure nested_put( map the_map_p, sequence the_keys_p, object the_value_p,
			integer operation_p = PUT, object deprecated_trigger_p = 0)
	atom temp_map_

	if length( the_keys_p ) = 1 then
		put( the_map_p, the_keys_p[1], the_value_p, operation_p )
	else
		temp_map_ = new_extra( get( the_map_p, the_keys_p[1] ) )
		nested_put( temp_map_, the_keys_p[2..$], the_value_p, operation_p )
		put( the_map_p, the_keys_p[1], temp_map_, PUT )
	end if
end procedure

--**
-- removes an entry with given key from a map.
--
-- Parameters:
--		# ##the_map_p## : the map to operate on
--		# ##key## : an object, the key to remove.
--
-- Comments:
--   * If ##key## is not on ##the_map_p##, the map is unchanged.
--   * If you need to remove all entries, see [[:clear]]
--
-- Example 1:
--   <eucode>
--   map the_map_p
--   the_map_p = new()
--   put(the_map_p, "Amy", 66.9)
--   remove(the_map_p, "Amy")
--   -- the_map_p is now an empty map again
--   </eucode>
--
-- See Also:
--		[[:clear]], [[:has]]
public procedure remove( map the_map_p, object key )
	machine_proc( M_MAP_REMOVE, { the_map_p, key } )
end procedure

--**
-- removes all entries in a map.
--
-- Parameters:
--		# ##the_map_p## : the map to operate on
--
-- Comments:
--   * This is much faster than removing each entry individually.
--   * If you need to remove just one entry, see [[:remove]]
--
-- Example 1:
--   <eucode>
--   map the_map_p
--   the_map_p = new()
--   put(the_map_p, "Amy", 66.9)
--   put(the_map_p, "Betty", 67.8)
--   clear(the_map_p)
--   -- the_map_p is now an empty map again
--   </eucode>
--
-- See Also:
--		[[:remove]], [[:has]]
--

public procedure clear( map the_map_p )
	machine_proc( M_MAP_CLEAR, the_map_p )
end procedure

--**
-- returns the number of entries in a map.
--
-- Parameters:
--   ##the_map_p## : the map being queried
--
-- Returns:
--   An **integer**, the number of entries it has.
--
-- Example 1:
--   <eucode>
--   map the_map_p = new()
--   put(the_map_p, 1, "a")
--   put(the_map_p, 2, "b")
--   ? size(the_map_p) -- outputs 2
--   </eucode>
--
-- See Also:
--   [[:statistics]]
--

public function size( map the_map_p )
	return machine_func( M_MAP_SIZE, the_map_p )
end function

public enum
	NUM_ENTRIES,
	NUM_IN_USE,
	NUM_BUCKETS,
	LARGEST_BUCKET,
	SMALLEST_BUCKET,
	AVERAGE_BUCKET,
	STDEV_BUCKET

--**
-- retrieves characteristics of a map.
--
-- Parameters:
--   # ##the_map_p## : the map being queried
--
-- Returns:
--   A **sequence**, of 7 integers:
--       * ##NUM_ENTRIES## ~-- bucket table capacity
--       * ##NUM_IN_USE## ~-- number of entries in use
--       * ##NUM_BUCKETS## ~-- number of occupied buckets
--       * ##LARGEST_BUCKET## ~-- size of largest bucket
--       * ##SMALLEST_BUCKET## ~-- size of smallest bucket
--       * ##AVERAGE_BUCKET## ~-- average size for a bucket
--       * ##STDEV_BUCKET## ~-- standard deviation for the bucket length series
--
-- Example 1:
--   <eucode>
--   sequence s = statistics(mymap)
--   printf(1, "The average size of the buckets is %d", s[AVERAGE_BUCKET])
--   </eucode>
--

public function statistics(map the_map_p)
	return machine_func( M_MAP_STATS, the_map_p )
end function

--**
-- returns all keys in a map.
--
-- Parameters:
--   # ##the_map_p##: the map being queried
--   # ##sorted_result##: optional integer. 0 [default] means insertion order
--                        and 1 means to sort the output before returning.
--
-- Returns:
--   A **sequence** made of all the keys in the map.
--
-- Example 1:
--   <eucode>
--   map the_map_p = new()
--   put(the_map_p, 10, "ten")
--   put(the_map_p, 20, "twenty")
--   put(the_map_p, 30, "thirty")
--   put(the_map_p, 40, "forty")
--
--   sequence k = keys(the_map_p, 1) -- {10,20,30,40}
--   </eucode>
--
-- See Also:
--   [[:has]], [[:values]], [[:pairs]]
--

public function keys( map the_map_p, integer sorted_result = 0 )
	return machine_func( M_MAP_KEYS, { the_map_p, sorted_result } )
end function

--**
-- returns values, without their keys, from a map.
--
-- Parameters:
--   # ##the_map## : the map being queried
--   # ##keys## : optional, key list of values to return.
--   # ##default_values## : optional default values for keys list
--
-- Returns:
--   A **sequence**, of all values stored in ##the_map##.
--
-- Example 1:
--   <eucode>
--   map the_map_p = new()
--   put(the_map_p, 10, "ten")
--   put(the_map_p, 20, "twenty")
--   sequence v = values(the_map_p, { 10, 50 }, -1) -- { "ten", -1 }
--   </eucode>
--
-- See Also:
--   [[:get]], [[:keys]], [[:pairs]]
--

public function values( map the_map, object keys = 0, object default_values = 0 )
	if sequence(keys) then
		if atom(default_values) then
			default_values = repeat(default_values, length(keys))
		elsif length(default_values) < length(keys) then
			default_values &= repeat(default_values[$], length(keys) - length(default_values))
		end if

		for i = 1 to length(keys) do
			keys[i] = get(the_map, keys[i], default_values[i])
		end for

		return keys
	end if

	return machine_func( M_MAP_VALUES, the_map )
end function

--**
-- returns all key:value pairs in a map.
--
-- Parameters:
--   # ##the_map## : the map to get the data from
--   # ##sorted_result## : optional integer. 0 [default] means insertion order
--                         and 1 means to sort the output before returning.
--
-- Returns:
--   A **sequence**, of all key:value pairs stored in ##the_map##. Each pair is a
--   sub-sequence in the form ##{key, value}##
--
-- Example 1:
-- <eucode>
-- map the_map_p = new()
-- put(the_map_p, 10, "ten")
-- put(the_map_p, 20, "twenty")
-- sequence keyvals = pairs(the_map_p, 1) -- {{10,"ten"},{20,"twenty"}}
-- </eucode>
--
-- See Also:
--		[[:get]], [[:keys]], [[:values]]
--

public function pairs( map the_map, integer sorted_result = 0 )
	return machine_func( M_MAP_PAIRS, { the_map, sorted_result } )
end function

--**
-- rehashes a map to increase performance. This procedure is deprecated in
-- favor of [[:rehash]].
--
-- Parameters:
--		# ##the_map_p## : the map being optimized
--		# ##deprecated_max_p## : unused
--      # ##deprecated_grow_p## : unused.
--
-- See Also:
--		[[:statistics]], [[:rehash]]
--

public procedure optimize(map the_map_p, integer deprecated_max_p = 0, atom deprecated_grow_p = 0)
	rehash( the_map_p )
end procedure

--**
-- loads a map from a file.
--
-- Parameters:
--		# ##input_file_name## : The file to load from. This file may have been created
--                          by the [[:save_map]] function. This can either be a
--                          name of a file or an already opened file handle.
--
-- Returns:
--		Either a **map**, with all the entries found in ##input_file_name##, or **-1**
--      if the file failed to open, or **-2** if the file is incorrectly formatted.
--
-- See Also:
--   [[:new]], [[:save_map]]
--

public function load_map(object input_file_name)
	integer file_handle
	object line_in
	object logical_line
	integer has_comment
	integer delim_pos
	object data_value
	object data_key
	sequence conv_res
	atom new_map
	sequence line_conts = ",${"

	if sequence(input_file_name) then
		file_handle = open(input_file_name, "rb")
	else
		file_handle = input_file_name
	end if

	if file_handle = -1 then
		return -1
	end if

	new_map = new(DEFAULT_SIZE)

	-- Look for a non-printable byte in the first 10 bytes. If none are found
	-- then this is a text-formatted file otherwise it is a 'raw' saved file.

	for i = 1 to 10 do
		delim_pos = getc(file_handle)
		if delim_pos = -1 then
			exit
		end if

		if not t_print(delim_pos) then
			if not t_space(delim_pos) then
				exit
			end if
		end if

		delim_pos = -1
	end for

	if delim_pos = -1 then
	-- A text format file
		close(file_handle)
		file_handle = open(input_file_name, "r")

		while sequence(logical_line) with entry do
			logical_line = search:match_replace({-2}, logical_line, "\\#3D")
			logical_line = search:match_replace({-3}, logical_line, "\\#23")
			logical_line = search:match_replace({-4}, logical_line, "\\#24")
			logical_line = search:match_replace({-5}, logical_line, "\\#2C")
			logical_line = search:match_replace({-6}, logical_line, "\\-")
			delim_pos = find('=', logical_line)
			if delim_pos > 0 then
				data_key = text:trim(logical_line[1..delim_pos-1])
				if length(data_key) > 0 then
					data_key = search:match_replace("\\#2C", data_key, ",")
					data_key = search:match_replace("\\#24", data_key, "$")
					data_key = search:match_replace("\\#22", data_key, "\"")
					data_key = search:match_replace("\\#3D", data_key, "=")
					data_key = search:match_replace("\\#23", data_key, "#")
					data_key = search:match_replace("\\-", data_key, "-")
					if not t_alpha(data_key[1]) then
						conv_res = stdget:value(data_key,,stdget:GET_LONG_ANSWER)
						if conv_res[1] = stdget:GET_SUCCESS then
							if conv_res[3] = length(data_key) then
								data_key = conv_res[2]
							end if
						end if
					end if

					data_value = text:trim(logical_line[delim_pos+1..$])
					if data_value[1] = '\"' and data_value[$] = '\"' then
						data_value = data_value[2..$-1]
					end if
					data_value = search:match_replace("\\#2C", data_value, ",")
					data_value = search:match_replace("\\#24", data_value, "$")
					data_value = search:match_replace("\\#22", data_value, "\"")
					data_value = search:match_replace("\\#3D", data_value, "=")
					data_value = search:match_replace("\\#23", data_value, "#")
					data_value = search:match_replace("\\-", data_value, "-")
					conv_res = stdget:value(data_value,,stdget:GET_LONG_ANSWER)
					if conv_res[1] = stdget:GET_SUCCESS then
						if conv_res[3] = length(data_value) then
							data_value = conv_res[2]
						end if
					end if

					put(new_map, data_key, data_value)
				end if
			end if
		entry
			logical_line = -1
			while sequence(line_in) with entry do

				if atom(logical_line) then
					logical_line = ""
				end if

				has_comment = match("--", line_in)

				if has_comment != 0 then
					line_in = text:trim(line_in[1..has_comment-1])
				else
					line_in = text:trim(line_in)
				end if

				logical_line &= line_in

				if length(line_in) then
					if not find(line_in[$], line_conts) then
						logical_line = search:match_replace(`",$"`, logical_line, "")
						logical_line = search:match_replace(`,$`, logical_line, "")
						exit
					end if
				end if
			entry
				line_in = gets(file_handle)
				integer in_quote = 0, last_in = -1, cur_in = -1
				if not equal(line_in, -1) then
					for i = 1 to length(line_in) do
						cur_in = line_in[i]
						if cur_in = '"' then
							in_quote = not in_quote
						elsif in_quote then
							if cur_in = '=' then
								cur_in = -2
							elsif cur_in = '#' then
								cur_in = -3
							elsif cur_in = '$' then
								cur_in = -4
							elsif cur_in = ',' then
								cur_in = -5
							elsif cur_in = '-' and last_in = '-' then
								cur_in = -6
								line_in[i-1] = -6
							end if
						end if
						line_in[i] = cur_in
						last_in = cur_in
					end for
				end if
			end while
		end while
	else
		io:seek(file_handle, 0)
		line_in = serialize:deserialize(file_handle)
		if atom(line_in) then
			return -2
		end if

		if length(line_in) > 1 then
			switch line_in[1] do
				case 1, 2 then
					data_key   = serialize:deserialize(file_handle)
					data_value = serialize:deserialize(file_handle)

					for i = 1 to length(data_key) do
						put(new_map, data_key[i], data_value[i])
					end for
				case else
					return -2
			end switch
		else
			return -2
		end if
	end if

	if sequence(input_file_name) then
		close(file_handle)
	end if

	return new_map
end function

public enum
	SM_TEXT,
	SM_RAW

--**
-- saves a map to a file.
--
-- Parameters:
--		# ##the_map_## : a map.
--		# ##file_name_p## : Either a sequence, the name of the file to save to,
--                         or an open file handle as returned by [[:open]]().
--		# ##type_## : an integer. SM_TEXT for a human-readable format (default),
--                SM_RAW for a smaller and faster format, but not human-readable.
--
-- Returns:
--	An **integer**, the number of keys saved to the file, or -1 if the
--                    save failed.
--
-- See Also:
--   [[:load_map]]
--

public function save_map(map the_map_, object file_name_p, integer type_ = SM_TEXT)
	integer file_handle_ = -2
	sequence keys_
	sequence values_

	if sequence(file_name_p) then
		if type_ = SM_TEXT then
			file_handle_ = open(file_name_p, "w")
		else
			file_handle_ = open(file_name_p, "wb")
		end if
	else
		file_handle_ = file_name_p
	end if

	if file_handle_ < 0 then
		return -1
	end if

	keys_ = keys(the_map_)
	values_ = values(the_map_)

	if type_ = SM_RAW then
		puts(file_handle_, serialize:serialize({
				2, -- saved map version
				datetime:format(now_gmt(), "%Y%m%d%H%M%S" ), -- date of this saved map
				info:version_string()} -- Euphoria version
				))
		puts(file_handle_, serialize:serialize(keys_))
		puts(file_handle_, serialize:serialize(values_))
	else
		for i = 1 to length(keys_) do
			keys_[i] = pretty:pretty_sprint(keys_[i], {2,0,1,0,"%d","%.15g",32,127,1,0})
			keys_[i] = search:match_replace("#", keys_[i], "\\#23")
			keys_[i] = search:match_replace("\"", keys_[i], "\\#22")
			keys_[i] = search:match_replace("$", keys_[i], "\\#24")
			keys_[i] = search:match_replace(",", keys_[i], "\\#2C")
			keys_[i] = search:match_replace("=", keys_[i], "\\#3D")
			keys_[i] = search:match_replace("-", keys_[i], "\\-")
			values_[i] = pretty:pretty_sprint(values_[i], {2,0,1,0,"%d","%.15g",32,127,1,0})
			values_[i] = search:match_replace("#", values_[i], "\\#23")
			values_[i] = search:match_replace("\"", values_[i], "\\#22")
			values_[i] = search:match_replace("$", values_[i], "\\#24")
			values_[i] = search:match_replace(",", values_[i], "\\#2C")
			values_[i] = search:match_replace("=", values_[i], "\\#3D")
			values_[i] = search:match_replace("-", values_[i], "\\-")

			printf(file_handle_, "%s = %s\n", {keys_[i], values_[i]})
		end for
	end if

	if sequence(file_name_p) then
		close(file_handle_)
	end if

	return length(keys_)
end function

--**
-- duplicates a map.
--
-- Parameters:
--   # ##source_map## : map to copy from
--   # ##dest_map## : optional, map to copy to
--   # ##put_operation## : optional, operation to use when ##dest_map## is used.
--                         The default is PUT.
--
-- Returns:
--   If ##dest_map## was not provided, an exact duplicate of ##source_map## otherwise
--   ##dest_map##, which does not have to be empty, is returned with the
--   new values copied from ##source_map##, according to the ##put_operation## value.
--
-- See Also:
--   [[:put]]
--

public function copy(map source_map, object dest_map = 0, integer put_operation = PUT)
	if map(dest_map) then
		sequence kv = pairs( source_map )
		for i = 1 to length( kv ) do
			put( dest_map, kv[i][1], kv[i][2], put_operation )
		end for
		return dest_map
	else
		atom h = machine_func( M_MAP_CLONE, source_map )
		return delete_routine( h, FREE_MAP_RID )
	end if
end function

--**
-- converts a set of key:value pairs to a map.
--
-- Parameters:
--   # ##kv_pairs## : A sequence containing any number of subsequences that
--                   have the format {KEY, VALUE}. These are loaded into a
--                   new map which is then returned by this function.
--
-- Returns:
--   A **map**, containing the data from ##kv_pairs##
--

public function new_from_kvpairs(sequence kv_pairs)
	object new_map

	new_map = new( floor(7 * length(kv_pairs) / 2) )
	for i = 1 to length(kv_pairs) do
		if length(kv_pairs[i]) = 2 then
			put(new_map, kv_pairs[i][1], kv_pairs[i][2])
		end if
	end for

	return new_map
end function

--**
-- converts a set of key:value pairs contained in a string to a map.
--
-- Parameters:
--   # ##kv_string## : A string containing any number of lines that
--                   have the format KEY=VALUE. These are loaded into a
--                   new map which is then returned by this function.
--
-- Returns:
--   A **map**, containing the data from ##kv_string##
--

public function new_from_string(sequence kv_string)
	return new_from_kvpairs( text:keyvalues(kv_string) )
end function

--**
-- calls a user-defined routine for each of the items in a map.
--
-- Parameters:
--   # ##source_map## : The map containing the data to process
--   # ##user_rid##: The routine_id of a user defined processing function
--   # ##user_data##: An object. Optional. This is passed, unchanged to each call
--                    of the user defined routine. By default, zero (0) is used.
--   # ##in_sorted_order##: An integer. Optional. If non-zero the items in the
--                    map are processed in ascending key sequence otherwise
--                    insertion order is used. By default they are not sorted.
--   # ##signal_boundary##: An integer; 0 (the default) means that the user
--                    routine is not called if the map is empty and when the
--                    last item is passed to the user routine, the Progress Code
--                    is not negative.
--
-- Returns:
-- An integer: 0 means that all the items were processed, and anything else is whatever
-- was returned by the user routine to abort the ##for_each## process.
--

public function for_each(map source_map, integer user_rid, object user_data = 0,
			integer in_sorted_order = 0, integer signal_boundary = 0)
	sequence lKV
	object lRes
	integer progress_code

	lKV = pairs(source_map, in_sorted_order)
	if length(lKV) = 0 and signal_boundary != 0 then
		return call_func(user_rid, {0,0,user_data,0} )
	end if

	for i = 1 to length(lKV) do
		if i = length(lKV) and signal_boundary then
			progress_code = -i
		else
			progress_code = i
		end if

		lRes = call_func(user_rid, {lKV[i][1], lKV[i][2], user_data, progress_code})
		if not equal(lRes, 0) then
			return lRes
		end if
	end for

	return 0
end function
