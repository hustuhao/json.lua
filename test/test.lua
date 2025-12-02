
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
  -- Handle table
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
  -- Handle scalar
  return a == b
end


test("numbers", function()
  local t = {
    [ "123.456"       ] = 123.456,
    [ "-123"          ] = -123,
    [ "-567.765"      ] = -567.765,
    [ "12.3"          ] = 12.3,
    [ "0"             ] = 0,
    [ "0.10000000012" ] = 0.10000000012,
  }
  for k, v in pairs(t) do
    local res = json.decode(k)
    assert( res == v, fmt("expected '%s', got '%s'", k, res) )
    local res = json.encode(v)
    assert( res == k, fmt("expected '%s', got '%s'", v, res) )
  end
  assert( json.decode("13e2") == 13e2 )
  assert( json.decode("13E+2") == 13e2 )
  assert( json.decode("13e-2") == 13e-2 )
end)


test("literals", function()
  assert( json.decode("true") == true )
  assert( json.encode(true) == "true" )
  assert( json.decode("false") == false )
  assert( json.encode(false) == "false" )
  assert( json.decode("null") == nil )
  assert( json.encode(nil) == "null")
end)


test("strings", function()
  local s = ""
  assert( s == json.decode( json.encode(s) ) )
  local s = "\\"
  assert( s == json.decode( json.encode(s) ) )
  local s = "Hello world"
  assert( s == json.decode( json.encode(s) ) )
  local s = "\0 \13 \27"
  assert( s == json.decode( json.encode(s) ) )
  local s = "\0\r\n\8"
  assert( s == json.decode( json.encode(s) ) )
end)


test("unicode", function()
  local s = "こんにちは世界"
  assert( s == json.decode( json.encode(s) ) )
end)


test("arrays", function()
  local t = { "cat", "dog", "owl" }
  assert( equal( t, json.decode( json.encode(t) ) ) )
end)


test("objects", function()
  local t = { x = 10, y = 20, z = 30 }
  assert( equal( t, json.decode( json.encode(t) ) ) )
end)


--test("strict decode", function()
--  local t = {
--    '{x : 1}',
--    '{x : hello}',
--    "{'x' : 1}",
--    '{"x" : nil}',
--    '{"x" : 0x10}',
--    '{"x" : 001}',
--    '{"x" : .1}',
--    '{"x" : 1, }',
--    '[1, 2, 3, ]',
--  }
--  for i, v in ipairs(t) do
--    local status = pcall(json.decode, v)
--    assert( not status, fmt("'%s' was parsed without error", v) )
--  end
--end)


test("decode invalid", function()
  local t = {
    '',
    ' ',
    '{',
    '[',
    '{"x" : ',
    '{"x" : 1',
    '{"x" : z }',
    '{"x" : 123z }',
    '{x : 123 }',
    '{10 : 123 }',
    '{]',
    '[}',
    '"a',
    '10 xx',
    '{}123'
  }
  for i, v in ipairs(t) do
    local status = pcall(json.decode, v)
    assert( not status, fmt("'%s' was parsed without error", v) )
  end
end)


test("decode invalid string", function()
  local t = {
    [["\z"]],
    [["\1"]],
    [["\u000z"]],
    [["\ud83d\ude0q"]],
    '"x\ny"',
    '"x\0y"',
  }
  for i, v in ipairs(t) do
    local status, err = pcall(json.decode, v)
    assert( not status, fmt("'%s' was parsed without error", v) )
  end
end)


test("decode escape", function()
  local t = {
    [ [["\u263a"]]        ] = '☺',
    [ [["\ud83d\ude02"]]  ] = '😂',
    [ [["\r\n\t\\\""]]    ] = '\r\n\t\\"',
    [ [["\\"]]            ] = '\\',
    [ [["\\\\"]]          ] = '\\\\',
    [ [["\/"]]            ] = '/',
    [ [["\\u \u263a"]]  ] = [[\u ☺]],
  }
  for k, v in pairs(t) do
    local res = json.decode(k)
    assert( res == v, fmt("expected '%s', got '%s'", v, res) )
  end
end)


test("decode empty", function()
  local t = {
    [ '[]' ] = {},
    [ '{}' ] = {},
    [ '""' ] = "",
  }
  for k, v in pairs(t) do
    local res = json.decode(k)
    assert( equal(res, v), fmt("'%s' did not equal expected", k) )
  end
end)


test("decode collection", function()
  local t = {
    [ '[1, 2, 3, 4, 5, 6]'            ] = {1, 2, 3, 4, 5, 6},
    [ '[1, 2, 3, "hello"]'            ] = {1, 2, 3, "hello"},
    [ '{ "name": "test", "id": 231 }' ] = {name = "test", id = 231},
    [ '{"x":1,"y":2,"z":[1,2,3]}'     ] = {x = 1, y = 2, z = {1, 2, 3}},
  }
  for k, v in pairs(t) do
    local res = json.decode(k)
    assert( equal(res, v), fmt("'%s' did not equal expected", k) )
  end
end)


test("encode invalid", function()
  local t = {
    { [1000] = "b" },
    { [ function() end ] = 12 },
    { nil, 2, 3, 4 },
    { x = 10, [1] = 2 },
    { [1] = "a", [3] = "b" },
    { x = 10, [4] = 5 },
  }
  for i, v in ipairs(t) do
    local status, res = pcall(json.encode, v)
    assert( not status, fmt("encoding idx %d did not result in an error", i) )
  end
end)


test("encode invalid number", function()
  local t = {
    math.huge,      -- inf
    -math.huge,     -- -inf
    math.huge * 0,  -- NaN
  }
  for i, v in ipairs(t) do
    local status, res = pcall(json.encode, v)
    assert( not status, fmt("encoding '%s' did not result in an error", v) )
  end
end)


test("encode escape", function()
  local t = {
    [ '"x"'       ] = [["\"x\""]],
    [ 'x\ny'      ] = [["x\ny"]],
    [ 'x\0y'      ] = [["x\u0000y"]],
    [ 'x\27y'     ] = [["x\u001by"]],
    [ '\r\n\t\\"' ] = [["\r\n\t\\\""]],
  }
  for k, v in pairs(t) do
    local res = json.encode(k)
    assert( res == v, fmt("'%s' was not escaped properly", k) )
  end
end)


-- Additional comprehensive tests

test("encode decode consistency", function()
  local t = {
    number = 42,
    string = "hello",
    boolean = true,
    null = nil,
    array = {1, 2, 3},
    object = {x = 10, y = 20}
  }
  local encoded = json.encode(t)
  local decoded = json.decode(encoded)
  assert( equal(decoded, t), "encode-decode should be consistent" )
end)


test("scientific notation", function()
  assert( json.decode("1e2") == 100 )
  assert( json.decode("1e+2") == 100 )
  assert( json.decode("1e-2") == 0.01 )
  assert( json.decode("2.5e3") == 2500 )
  assert( json.decode("3.7e-2") == 0.037 )
end)


test("negative numbers", function()
  assert( json.decode("-0") == 0 )
  assert( json.decode("-1") == -1 )
  assert( json.decode("-123.456") == -123.456 )
  assert( json.decode("-1e5") == -100000 )
end)


test("leading zeros", function()
  -- Note: json.lua accepts leading zeros (lenient parsing)
  -- Strict JSON spec doesn't allow this, but this implementation does
  assert( json.decode("01") == 1, "leading zero should parse to 1" )
  assert( json.decode("00") == 0, "leading zeros should parse to 0" )

  -- 0.xxx is always valid
  assert( json.decode("0.1") == 0.1 )
end)


test("integer precision", function()
  -- Test that integers don't get unnecessary decimal points
  assert( json.encode(1) == "1" )
  assert( json.encode(100) == "100" )
  assert( json.encode(-50) == "-50" )

  -- Large integers should maintain precision
  local large = 1234567890
  local encoded = json.encode(large)
  local decoded = json.decode(encoded)
  assert( decoded == large, "large integer should maintain precision" )
end)


test("float precision", function()
  assert( json.encode(1.5) == "1.5" )
  assert( json.encode(0.1) == "0.1" )
  assert( json.encode(-3.14) == "-3.14" )
end)


test("boolean values", function()
  assert( json.encode(true) == "true" )
  assert( json.encode(false) == "false" )
  assert( json.decode("true") == true )
  assert( json.decode("false") == false )
end)


test("null values", function()
  assert( json.encode(nil) == "null" )
  assert( json.decode("null") == nil )

  -- Null in arrays
  -- Note: Lua's # operator stops at first nil, so [1, null, 3] has #arr == 1
  -- But elements can still be accessed by index
  local arr = json.decode('[1, null, 3]')
  assert( arr[1] == 1, "first element should be 1" )
  assert( arr[2] == nil, "second element should be nil" )
  assert( arr[3] == 3, "third element should be 3" )
  -- Note: #arr == 1 due to Lua table semantics (stops at first nil)
end)


test("empty string", function()
  assert( json.encode("") == '""' )
  assert( json.decode('""') == "" )
end)


test("whitespace strings", function()
  local t = {
    [ '" "'   ] = " ",
    [ '"  "'  ] = "  ",
    [ '" \\t "' ] = " \t ",
  }
  for k, v in pairs(t) do
    local res = json.decode(k)
    assert( res == v, fmt("whitespace string failed: expected '%s'", v) )
  end
end)


test("nested arrays", function()
  local t = {1, {2, {3, {4, 5}}}}
  local encoded = json.encode(t)
  local decoded = json.decode(encoded)
  assert( equal(decoded, t), "nested arrays should work" )
end)


test("nested objects", function()
  local t = {
    a = {
      b = {
        c = {
          d = "deep"
        }
      }
    }
  }
  local encoded = json.encode(t)
  local decoded = json.decode(encoded)
  assert( equal(decoded, t), "nested objects should work" )
end)


test("mixed nesting", function()
  local t = {
    users = {
      { name = "Alice", tags = {"admin", "user"} },
      { name = "Bob", tags = {"user"} }
    }
  }
  local encoded = json.encode(t)
  local decoded = json.decode(encoded)
  assert( equal(decoded, t), "mixed nesting should work" )
end)


test("array with single element", function()
  local t = {42}
  local encoded = json.encode(t)
  assert( encoded == "[42]" )
  local decoded = json.decode(encoded)
  assert( equal(decoded, t) )
end)


test("object with single key", function()
  local t = {x = 10}
  local encoded = json.encode(t)
  local decoded = json.decode(encoded)
  assert( equal(decoded, t) )
end)


test("special characters in strings", function()
  local specials = {
    "tab:\t",
    "newline:\n",
    "carriage:\r",
    "quote:\"",
    "backslash:\\\\",
    "slash:/",
    "mixed:\t\n\r\"\\/"
  }
  for _, str in ipairs(specials) do
    local encoded = json.encode(str)
    local decoded = json.decode(encoded)
    assert( decoded == str, fmt("special character test failed for: %s", str) )
  end
end)


test("unicode BMP characters", function()
  local unicode_tests = {
    "English",
    "中文",
    "日本語",
    "한글",
    "Русский",
    "العربية",
    "עברית",
  }
  for _, str in ipairs(unicode_tests) do
    local encoded = json.encode(str)
    local decoded = json.decode(encoded)
    assert( decoded == str, fmt("unicode failed for: %s", str) )
  end
end)


test("emoji support", function()
  local emoji_str = "Hello 😀 World 🌍"
  local encoded = json.encode(emoji_str)
  local decoded = json.decode(encoded)
  assert( decoded == emoji_str, "emoji should be preserved" )
end)


test("numbers as strings", function()
  assert( json.decode('"123"') == "123" )
  assert( json.decode('"3.14"') == "3.14" )
  assert( json.decode('"-42"') == "-42" )
end)


test("booleans as strings", function()
  assert( json.decode('"true"') == "true" )
  assert( json.decode('"false"') == "false" )
end)


test("null as string", function()
  assert( json.decode('"null"') == "null" )
end)


test("json in json", function()
  local inner = json.encode({x = 10})
  local outer = json.encode({json = inner})
  local decoded = json.decode(outer)
  assert( type(decoded.json) == "string" )
  local inner_decoded = json.decode(decoded.json)
  assert( inner_decoded.x == 10 )
end)


test("trailing commas accepted", function()
  -- Note: json.lua accepts trailing commas (lenient parsing)
  -- Strict JSON spec doesn't allow this, but this implementation does
  local arr = json.decode('[1, 2, 3,]')
  assert( equal(arr, {1, 2, 3}), "array with trailing comma should parse" )

  local obj = json.decode('{"x": 1,}')
  assert( obj.x == 1, "object with trailing comma should parse" )
end)


test("comments not allowed", function()
  local status = pcall(json.decode, '{"x": 1 /* comment */}')
  assert( not status, "comments should not be allowed" )

  local status = pcall(json.decode, '{"x": 1 // comment\n}')
  assert( not status, "comments should not be allowed" )
end)


test("unquoted keys rejected", function()
  local status = pcall(json.decode, '{x: 1}')
  assert( not status, "unquoted keys should be rejected" )
end)


test("single quotes rejected", function()
  local status = pcall(json.decode, "{'x': 1}")
  assert( not status, "single quotes should be rejected" )
end)


test("undefined rejected", function()
  local status = pcall(json.decode, '{"x": undefined}')
  assert( not status, "undefined should be rejected" )
end)


test("NaN and Infinity rejected on encode", function()
  local status = pcall(json.encode, 0/0)  -- NaN
  assert( not status, "NaN should be rejected" )

  local status = pcall(json.encode, math.huge)  -- Infinity
  assert( not status, "Infinity should be rejected" )

  local status = pcall(json.encode, -math.huge)  -- -Infinity
  assert( not status, "-Infinity should be rejected" )
end)


test("function values rejected", function()
  local t = {func = function() end}
  local status = pcall(json.encode, t)
  assert( not status, "function values should be rejected" )
end)


test("circular reference rejected", function()
  local t = {x = 10}
  t.self = t
  local status = pcall(json.encode, t)
  assert( not status, "circular reference should be rejected" )
end)


test("very deep nesting", function()
  -- Create a structure at medium depth
  local t = {}
  local current = t
  for i = 1, 100 do
    current[1] = {}
    current = current[1]
  end

  -- Should succeed (under MAX_DEPTH limit)
  local status, encoded = pcall(json.encode, t)
  assert( status, "medium depth should succeed" )

  -- Should be able to decode
  local decoded = json.decode(encoded)
  assert( type(decoded) == "table" )
end)


test("whitespace tolerance", function()
  local tests = {
    { '  {"x": 1}  ', {x = 1} },
    { '[\n1,\n2,\n3\n]', {1, 2, 3} },
    { '{ "x" : 1 , "y" : 2 }', {x = 1, y = 2} },
    { '  [  1  ,  2  ,  3  ]  ', {1, 2, 3} },
  }
  for _, test in ipairs(tests) do
    local decoded = json.decode(test[1])
    assert( equal(decoded, test[2]), fmt("whitespace test failed: %s", test[1]) )
  end
end)


test("empty containers", function()
  assert( equal(json.decode('[]'), {}) )
  assert( equal(json.decode('{}'), {}) )
  assert( equal(json.decode('[[], {}]'), {{}, {}}) )
end)


test("key order independence", function()
  local json1 = '{"a": 1, "b": 2}'
  local json2 = '{"b": 2, "a": 1}'
  local decoded1 = json.decode(json1)
  local decoded2 = json.decode(json2)
  assert( equal(decoded1, decoded2), "key order should not matter" )
end)


test("large array index", function()
  local t = {}
  t[1] = "a"
  t[1000] = "b"
  -- This is sparse and should fail
  local status = pcall(json.encode, t)
  assert( not status, "large index gap should be detected as sparse" )
end)


test("zero value handling", function()
  assert( json.decode("0") == 0 )
  assert( json.decode("-0") == 0 )
  assert( json.decode("0.0") == 0 )
  assert( json.encode(0) == "0" )
end)


test("boundary integers", function()
  -- Test various integer boundaries
  local tests = {
    0, 1, -1, 10, -10, 100, -100,
    1000, -1000, 10000, -10000,
    1000000, -1000000,
  }
  for _, num in ipairs(tests) do
    local encoded = json.encode(num)
    local decoded = json.decode(encoded)
    assert( decoded == num, fmt("boundary test failed for: %d", num) )
    assert( not encoded:match("%."), fmt("integer %d should not have decimal point", num) )
  end
end)


test("small floats", function()
  local tests = {0.1, 0.01, 0.001, 0.0001, -0.1, -0.01}
  for _, num in ipairs(tests) do
    local encoded = json.encode(num)
    local decoded = json.decode(encoded)
    assert( math.abs(decoded - num) < 1e-10, fmt("small float failed: %f", num) )
  end
end)


test("coordinate values typical in OCR", function()
  local coords = {
    x = 1920,
    y = 1080,
    width = 800,
    height = 600
  }
  local encoded = json.encode(coords)
  local decoded = json.decode(encoded)

  -- All coordinates should be exact integers
  assert( decoded.x == 1920 )
  assert( decoded.y == 1080 )
  assert( decoded.width == 800 )
  assert( decoded.height == 600 )
end)


test("realistic OCR result", function()
  local ocr = {
    text = "SUBMIT",
    confidence = 0.98,
    bbox = {x = 100, y = 200, width = 150, height = 50}
  }

  local encoded = json.encode(ocr)
  local decoded = json.decode(encoded)

  assert( decoded.text == "SUBMIT" )
  assert( decoded.bbox.x == 100 )
  assert( decoded.bbox.y == 200 )
  assert( math.abs(decoded.confidence - 0.98) < 0.001 )
end)


print("\n=== All Tests Completed ===\n")
