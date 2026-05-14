





















@tool
class_name CommonUtils

static var error_count: int
static var warning_count: int

static func get_bitmask_integer_from_string(mask_string: String, max_len: int):
    var ret: int = 0
    var s1_arr = mask_string.split(",", false)
    for s1 in s1_arr:
        if s1.contains("-"):
            var s2_arr = s1.split("-", false, 1)
            var i1 = int(s2_arr[0]) if s2_arr[0].is_valid_int() else 0
            var i2 = int(s2_arr[1]) if s2_arr[1].is_valid_int() else 0
            if i1 == 0 or i2 == 0 or i1 > i2: continue
            for i in range(i1, i2 + 1):
                if i <= max_len:
                    ret += int(pow(2, i - 1))
        elif s1.is_valid_int():
            var i = int(s1)
            if i <= max_len:
                ret += int(pow(2, i - 1))
    return ret


static func get_right_typed_value(type: String, val: String):
    if type == "bool":
        return val == "true"
    elif type == "float":
        return float(val)
    elif type == "int":
        return int(val)
    elif type == "color":

        if val.length() == 9: val = val[0] + val.substr(3) + val.substr(1, 2)
        return val
    else:

        if val.ends_with(".0"):
            val = val.replace(".0", "")
        return val
