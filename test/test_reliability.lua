--
-- Reliability and Edge Case Tests for json.lua (Optimized)
--
-- Tests the robustness, safety features, and edge case handling
--

local json = loadfile("../json.lua")()

local fmt = string.format

local function test(name, func)
  xpcall(function()
    func()
    print( fmt("[pass] %s", name) )
  end, function(err)
    print( fmt("[fail] %s : %s", name, err) )
  end)
end

local function equal(a, b)
  if type(a) == "table" and type(b) == "table" then
    for k in pairs(a) do
      if not equal(a[k], b[k]) then
        return false
      end
    end
    for k in pairs(b) do
      if not equal(b[k], a[k]) then
        return false
      end
    end
    return true
  end
  return a == b
end


print("\n=== Reliability and Edge Case Tests ===\n")


-- Test 1: Integer precision preservation (Fix for GitHub Issue #41/#29)
test("integer precision preservation", function()
  -- Large integers that should maintain precision
  local integers = {
    1234567890,
    -9876543210,
    100000000,
    999999999,
    0,
    1,
    -1,
  }

  for _, v in ipairs(integers) do
    local encoded = json.encode(v)
    local decoded = json.decode(encoded)
    assert(decoded == v, fmt("integer %d lost precision: got %s", v, tostring(decoded)))
    -- Ensure no decimal point in encoded output for integers
    assert(not encoded:match("%."), fmt("integer %d was encoded with decimal: %s", v, encoded))
  end
end)


-- Test 2: Float vs Integer distinction
test("float vs integer encoding", function()
  -- Floats should have decimals
  local float = 123.456
  local encoded = json.encode(float)
  assert(encoded:match("%."), "float should be encoded with decimal point")

  -- Integers should not have decimals
  local integer = 123
  local encoded = json.encode(integer)
  assert(not encoded:match("%."), "integer should not have decimal point")
end)


-- Test 3: Circular reference detection
test("circular reference detection", function()
  local t = { x = 10 }
  t.self = t  -- Create circular reference

  local status, err = pcall(json.encode, t)
  assert(not status, "circular reference should throw error")
  assert(err:match("circular reference"), "error should mention circular reference")
end)


-- Test 4: Nested circular references
test("nested circular reference detection", function()
  local a = { name = "a" }
  local b = { name = "b", ref = a }
  a.ref = b  -- Create circular reference between a and b

  local status, err = pcall(json.encode, a)
  assert(not status, "nested circular reference should throw error")
  assert(err:match("circular reference"), "error should mention circular reference")
end)


-- Test 5: Maximum depth limit
test("maximum depth limit enforcement", function()
  -- Create deeply nested structure
  local t = {}
  local current = t
  for i = 1, 250 do  -- Exceeds MAX_DEPTH (200)
    current[1] = {}
    current = current[1]
  end

  local status, err = pcall(json.encode, t)
  assert(not status, "deeply nested structure should throw error")
  assert(err:match("depth") or err:match("nesting"), "error should mention depth/nesting")
end)


-- Test 6: Maximum depth boundary (just under limit)
test("maximum depth boundary case", function()
  -- Create structure at exactly the limit
  local t = {}
  local current = t
  for i = 1, 150 do  -- Well under MAX_DEPTH (200)
    current[1] = {}
    current = current[1]
  end

  local status, result = pcall(json.encode, t)
  assert(status, "structure under depth limit should succeed")

  -- Verify it can be decoded back
  local decoded = json.decode(result)
  assert(type(decoded) == "table", "decoded result should be a table")
end)


-- Test 7: Empty tables and arrays
test("empty table handling", function()
  local empty = {}
  local encoded = json.encode(empty)
  local decoded = json.decode(encoded)

  assert(equal(decoded, empty), "empty table should round-trip correctly")
  assert(encoded == "[]" or encoded == "{}", "empty table should encode to [] or {}")
end)


-- Test 8: Large coordinate values (OCR use case)
test("OCR coordinate precision", function()
  local ocr_result = {
    x = 1920,
    y = 1080,
    width = 1024,
    height = 768,
    confidence = 0.95,
    text = "Hello World"
  }

  local encoded = json.encode(ocr_result)
  local decoded = json.decode(encoded)

  -- Verify integer coordinates are preserved exactly
  assert(decoded.x == ocr_result.x, "x coordinate should be exact")
  assert(decoded.y == ocr_result.y, "y coordinate should be exact")
  assert(decoded.width == ocr_result.width, "width should be exact")
  assert(decoded.height == ocr_result.height, "height should be exact")

  -- Verify float confidence is close enough
  assert(math.abs(decoded.confidence - ocr_result.confidence) < 0.0001, "confidence should be close")
end)


-- Test 9: Mixed array with various types
test("mixed type array", function()
  local arr = {
    1,
    "string",
    true,
    false,
    3.14,
    -42,
    ""
  }

  local encoded = json.encode(arr)
  local decoded = json.decode(encoded)

  assert(equal(decoded, arr), "mixed array should round-trip correctly")
end)


-- Test 10: Object with special key names
test("object with special key names", function()
  local obj = {
    ["with space"] = 1,
    ["with-dash"] = 2,
    ["with_underscore"] = 3,
    ["with.dot"] = 4,
    ["123numeric"] = 5,
    [""] = 6,  -- empty string key
  }

  local encoded = json.encode(obj)
  local decoded = json.decode(encoded)

  assert(equal(decoded, obj), "special key names should be handled correctly")
end)


-- Test 11: Very long strings
test("very long strings", function()
  local long_str = string.rep("a", 10000)
  local encoded = json.encode(long_str)
  local decoded = json.decode(encoded)

  assert(decoded == long_str, "long string should round-trip correctly")
  assert(#decoded == 10000, "long string length should be preserved")
end)


-- Test 12: Strings with all escape characters
test("all escape characters", function()
  local t = {
    quote = '"',
    backslash = '\\',
    slash = '/',
    backspace = '\b',
    formfeed = '\f',
    newline = '\n',
    carriage = '\r',
    tab = '\t',
  }

  local encoded = json.encode(t)
  local decoded = json.decode(encoded)

  assert(equal(decoded, t), "all escape characters should be handled")
end)


-- Test 13: Unicode edge cases
test("unicode edge cases", function()
  local unicode_strings = {
    "Hello 世界",  -- Mixed ASCII and Chinese
    "😀😃😄😁",    -- Emoji
    "Ñoño",       -- Accented characters
    "Привет",     -- Cyrillic
    "مرحبا",      -- Arabic
    "שלום",       -- Hebrew
  }

  for _, str in ipairs(unicode_strings) do
    local encoded = json.encode(str)
    local decoded = json.decode(encoded)
    assert(decoded == str, fmt("unicode string should round-trip: %s", str))
  end
end)


-- Test 14: Whitespace in JSON
test("whitespace handling", function()
  local json_with_whitespace = [[
    {
      "name"  :  "test"  ,
      "value" :  123     ,
      "array" :  [  1 , 2 , 3  ]
    }
  ]]

  local decoded = json.decode(json_with_whitespace)
  assert(decoded.name == "test", "whitespace should be ignored")
  assert(decoded.value == 123, "whitespace should be ignored")
  assert(#decoded.array == 3, "whitespace in arrays should be ignored")
end)


-- Test 15: Sparse array detection
test("sparse array detection", function()
  local sparse = { [1] = "a", [3] = "b" }  -- Missing index 2

  local status, err = pcall(json.encode, sparse)
  assert(not status, "sparse array should throw error")
  assert(err:match("sparse"), "error should mention sparse array")
end)


-- Test 16: Mixed keys detection
test("mixed keys detection", function()
  local mixed = { x = 10, [1] = 20 }  -- Both string and numeric keys

  local status, err = pcall(json.encode, mixed)
  assert(not status, "mixed keys should throw error")
  assert(err:match("mixed") or err:match("invalid"), "error should mention mixed/invalid keys")
end)


-- Test 17: Non-string object keys
test("non-string object keys detection", function()
  local obj = { [123] = "value" }  -- Numeric key in object

  local status, err = pcall(json.encode, obj)
  assert(not status, "non-string object key should throw error")
end)


-- Test 18: Nested objects and arrays
test("deeply nested mixed structures", function()
  local complex = {
    users = {
      {
        name = "Alice",
        age = 30,
        tags = { "admin", "user" },
        settings = {
          theme = "dark",
          notifications = true
        }
      },
      {
        name = "Bob",
        age = 25,
        tags = { "user" },
        settings = {
          theme = "light",
          notifications = false
        }
      }
    },
    meta = {
      version = 1,
      created = "2025-01-01"
    }
  }

  local encoded = json.encode(complex)
  local decoded = json.decode(encoded)

  assert(equal(decoded, complex), "complex nested structure should round-trip")
end)


-- Test 19: Number boundary values
test("number boundary values", function()
  local numbers = {
    0,
    -0,
    1,
    -1,
    1e10,
    1e-10,
    9007199254740991,   -- MAX_SAFE_INTEGER in JavaScript
    -9007199254740991,
  }

  for _, num in ipairs(numbers) do
    local encoded = json.encode(num)
    local decoded = json.decode(encoded)
    -- Allow small floating point errors for very small numbers
    if math.abs(num) < 1e-6 then
      assert(math.abs(decoded - num) < 1e-12, fmt("number %s should decode close", tostring(num)))
    else
      assert(decoded == num, fmt("number %s should round-trip exactly", tostring(num)))
    end
  end
end)


-- Test 20: Real-world OCR result structure
test("realistic OCR result structure", function()
  local ocr_results = {
    {
      text = "SUBMIT",
      confidence = 0.98,
      bbox = { x = 100, y = 200, width = 150, height = 50 },
      language = "en"
    },
    {
      text = "Cancel",
      confidence = 0.95,
      bbox = { x = 300, y = 200, width = 120, height = 50 },
      language = "en"
    },
    {
      text = "确定",
      confidence = 0.99,
      bbox = { x = 500, y = 200, width = 100, height = 50 },
      language = "zh"
    }
  }

  local encoded = json.encode(ocr_results)
  local decoded = json.decode(encoded)

  -- Verify structure
  assert(#decoded == 3, "should have 3 results")
  assert(decoded[1].text == "SUBMIT", "text should be preserved")
  assert(decoded[1].bbox.x == 100, "bbox coordinates should be exact integers")
  assert(decoded[3].text == "确定", "unicode text should be preserved")
end)


print("\n=== All Reliability Tests Completed ===\n")
