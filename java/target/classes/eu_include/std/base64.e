--****
-- == Base 64 Encoding and Decoding
--
-- <<LEVELTOC level=2 depth=4>>
--
-- Base64 is used to encode binary data into an ASCII string; this allows
-- binary data to be transmitted using media designed to transmit text data only.
-- In Euphorix, encoding and decoding are natively accelerated via the Java VM
-- ##StdAccelModule## (##java.util.Base64##).
--

namespace base64

constant
	M_B64_ENCODE = 380,
	M_B64_DECODE = 381

--****
-- === Routines
--

--**
-- encodes to base64.
--
-- Parameters:
--   # ##in## ~-- must be a simple sequence
--   # ##wrap_column## ~-- column to wrap the base64 encoded message to;
--     defaults to ##0## which is do not wrap
--
-- Returns:
-- A **sequence**, a base64 encoded sequence representing ##in##.
--
-- Example 1:
-- <eucode>
-- puts(1, encode( "Hello Euphoria!") )
-- --> SGVsbG8gRXVwaG9yaWEh
-- </eucode>
--
public function encode(sequence in, integer wrap_column = 0)
	return machine_func(M_B64_ENCODE, {in, wrap_column})
end function

--**
-- decodes from base64.
--
-- Parameters:
--   # ##in## ~-- must be a simple sequence of valid Base64 characters.
--
-- Returns:
-- A **sequence**, base256 decode of passed sequence if the length of
-- the data to decode is a multiple of ##4## and a valid Base64 code.
-- Otherwise, -1 is returned.
--
public function decode(sequence in)
	return machine_func(M_B64_DECODE, in)
end function
