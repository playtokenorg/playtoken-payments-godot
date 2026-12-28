extends RefCounted

const ZERO: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
const ONE: Array[int] = [1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
const D: Array[int] = [0x78a3, 0x1359, 0x4dca, 0x75eb, 0xd8ab, 0x4141, 0x0a4d, 0x0070, 0xe898, 0x7779, 0x4079, 0x8cc7, 0xfe73, 0x2b6f, 0x6cee, 0x5203]
const D2: Array[int] = [0xf159, 0x26b2, 0x9b94, 0xebd6, 0xb156, 0x8283, 0x149a, 0x00e0, 0xd130, 0xeef3, 0x80f2, 0x198e, 0xfce7, 0x56df, 0xd9dc, 0x2406]
const X: Array[int] = [0xd51a, 0x8f25, 0x2d60, 0xc956, 0xa7b2, 0x9525, 0xc760, 0x692c, 0xdc5c, 0xfdd6, 0xe231, 0xc0a4, 0x53fe, 0xcd6e, 0x36d3, 0x2169]
const Y: Array[int] = [0x6658, 0x6666, 0x6666, 0x6666, 0x6666, 0x6666, 0x6666, 0x6666, 0x6666, 0x6666, 0x6666, 0x6666, 0x6666, 0x6666, 0x6666, 0x6666]
const ROOT: Array[int] = [0xa0b0, 0x4a0e, 0x1b27, 0xc4ee, 0xe478, 0xad2f, 0x1806, 0x2f43, 0xd7a7, 0x3dfb, 0x0099, 0x2b4d, 0xdf0b, 0x4fc1, 0x2480, 0x2b83]
const L: Array[int] = [0xed, 0xd3, 0xf5, 0x5c, 0x1a, 0x63, 0x12, 0x58, 0xd6, 0x9c, 0xf7, 0xa2, 0xde, 0xf9, 0xde, 0x14, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0x10]
const START: Array[int] = [
	0x6a09e667, 0xf3bcc908, 0xbb67ae85, 0x84caa73b, 0x3c6ef372, 0xfe94f82b, 0xa54ff53a, 0x5f1d36f1,
	0x510e527f, 0xade682d1, 0x9b05688c, 0x2b3e6c1f, 0x1f83d9ab, 0xfb41bd6b, 0x5be0cd19, 0x137e2179,
]
const ROUNDS: Array[int] = [
	0x428a2f98, 0xd728ae22, 0x71374491, 0x23ef65cd, 0xb5c0fbcf, 0xec4d3b2f, 0xe9b5dba5, 0x8189dbbc,
	0x3956c25b, 0xf348b538, 0x59f111f1, 0xb605d019, 0x923f82a4, 0xaf194f9b, 0xab1c5ed5, 0xda6d8118,
	0xd807aa98, 0xa3030242, 0x12835b01, 0x45706fbe, 0x243185be, 0x4ee4b28c, 0x550c7dc3, 0xd5ffb4e2,
	0x72be5d74, 0xf27b896f, 0x80deb1fe, 0x3b1696b1, 0x9bdc06a7, 0x25c71235, 0xc19bf174, 0xcf692694,
	0xe49b69c1, 0x9ef14ad2, 0xefbe4786, 0x384f25e3, 0x0fc19dc6, 0x8b8cd5b5, 0x240ca1cc, 0x77ac9c65,
	0x2de92c6f, 0x592b0275, 0x4a7484aa, 0x6ea6e483, 0x5cb0a9dc, 0xbd41fbd4, 0x76f988da, 0x831153b5,
	0x983e5152, 0xee66dfab, 0xa831c66d, 0x2db43210, 0xb00327c8, 0x98fb213f, 0xbf597fc7, 0xbeef0ee4,
	0xc6e00bf3, 0x3da88fc2, 0xd5a79147, 0x930aa725, 0x06ca6351, 0xe003826f, 0x14292967, 0x0a0e6e70,
	0x27b70a85, 0x46d22ffc, 0x2e1b2138, 0x5c26c926, 0x4d2c6dfc, 0x5ac42aed, 0x53380d13, 0x9d95b3df,
	0x650a7354, 0x8baf63de, 0x766a0abb, 0x3c77b2a8, 0x81c2c92e, 0x47edaee6, 0x92722c85, 0x1482353b,
	0xa2bfe8a1, 0x4cf10364, 0xa81a664b, 0xbc423001, 0xc24b8b70, 0xd0f89791, 0xc76c51a3, 0x0654be30,
	0xd192e819, 0xd6ef5218, 0xd6990624, 0x5565a910, 0xf40e3585, 0x5771202a, 0x106aa070, 0x32bbd1b8,
	0x19a4c116, 0xb8d2d0c8, 0x1e376c08, 0x5141ab53, 0x2748774c, 0xdf8eeb99, 0x34b0bcb5, 0xe19b48a8,
	0x391c0cb3, 0xc5c95a63, 0x4ed8aa4a, 0xe3418acb, 0x5b9cca4f, 0x7763e373, 0x682e6ff3, 0xd6b2b8a3,
	0x748f82ee, 0x5defb2fc, 0x78a5636f, 0x43172f60, 0x84c87814, 0xa1f0ab72, 0x8cc70208, 0x1a6439ec,
	0x90befffa, 0x23631e28, 0xa4506ceb, 0xde82bde9, 0xbef9a3f7, 0xb2c67915, 0xc67178f2, 0xe372532b,
	0xca273ece, 0xea26619c, 0xd186b8c7, 0x21c0c207, 0xeada7dd6, 0xcde0eb1e, 0xf57d4f7f, 0xee6ed178,
	0x06f067aa, 0x72176fba, 0x0a637dc5, 0xa2c898a6, 0x113f9804, 0xbef90dae, 0x1b710b35, 0x131c471b,
	0x28db77f5, 0x23047d84, 0x32caab7b, 0x40c72493, 0x3c9ebe0a, 0x15c9bebc, 0x431d67c4, 0x9c100d4c,
	0x4cc5d4be, 0xcb3e42b6, 0x597f299c, 0xfc657e2a, 0x5fcb6fab, 0x3ad6faec, 0x6c44198c, 0x4a475817,
]
const MOST := 0x7fffffffffffffff


static func public_key(key_seed: PackedByteArray) -> PackedByteArray:
	return _pack(_multiply_base(_secret(key_seed)))


static func sign(key_seed: PackedByteArray, message: PackedByteArray) -> PackedByteArray:
	var secret := _secret(key_seed)
	var key := _pack(_multiply_base(secret))
	var r := _reduce(sha512(sha512(key_seed).slice(32) + message))
	var point := _pack(_multiply_base(r))
	var h := _reduce(sha512(point + key + message))
	var total := PackedInt64Array()
	total.resize(64)
	for i in 32:
		total[i] = r[i]
	for i in 32:
		for j in 32:
			total[i + j] += h[i] * secret[j]
	return point + _modulo(total)


static func verify(key: PackedByteArray, message: PackedByteArray, signature: PackedByteArray) -> bool:
	if key.size() != 32 or signature.size() != 64:
		return false
	var point := signature.slice(0, 32)
	var s := signature.slice(32)
	if not _reduced(s):
		return false
	var a := _unpack_negative(key)
	if a.is_empty():
		return false
	var result := _add(_multiply(a, _reduce(sha512(point + key + message))), _multiply_base(s))
	return _pack(result) == point


static func sha512(message: PackedByteArray) -> PackedByteArray:
	var data := message.duplicate()
	data.append(0x80)
	while data.size() % 128 != 112:
		data.append(0)
	var bits := message.size() * 8
	for i in 8:
		data.append(0)
	for i in range(7, -1, -1):
		data.append((bits >> (8 * i)) & 0xff)
	var k := _words(ROUNDS)
	var state := _words(START)
	var w := PackedInt64Array()
	w.resize(80)
	for block in range(0, data.size(), 128):
		for i in 16:
			var word := 0
			for j in 8:
				word = (word << 8) | data[block + 8 * i + j]
			w[i] = word
		for i in range(16, 80):
			var x := w[i - 15]
			var y := w[i - 2]
			var s0 := _rotate(x, 1) ^ _rotate(x, 8) ^ ((x >> 7) & (MOST >> 6))
			var s1 := _rotate(y, 19) ^ _rotate(y, 61) ^ ((y >> 6) & (MOST >> 5))
			w[i] = w[i - 16] + s0 + w[i - 7] + s1
		var a := state[0]
		var b := state[1]
		var c := state[2]
		var d := state[3]
		var e := state[4]
		var f := state[5]
		var g := state[6]
		var h := state[7]
		for i in 80:
			var t1 := h + (_rotate(e, 14) ^ _rotate(e, 18) ^ _rotate(e, 41)) + ((e & f) ^ (~e & g)) + k[i] + w[i]
			var t2 := (_rotate(a, 28) ^ _rotate(a, 34) ^ _rotate(a, 39)) + ((a & b) ^ (a & c) ^ (b & c))
			h = g
			g = f
			f = e
			e = d + t1
			d = c
			c = b
			b = a
			a = t1 + t2
		var next := [a, b, c, d, e, f, g, h]
		for i in 8:
			state[i] += next[i]
	var result := PackedByteArray()
	for word in state:
		for i in range(7, -1, -1):
			result.append((word >> (8 * i)) & 0xff)
	return result


static func _words(halves: Array[int]) -> PackedInt64Array:
	var result := PackedInt64Array()
	for i in range(0, halves.size(), 2):
		result.append((halves[i] << 32) | halves[i + 1])
	return result


static func _rotate(x: int, n: int) -> int:
	return ((x >> n) & (MOST >> (n - 1))) | (x << (64 - n))


static func _secret(key_seed: PackedByteArray) -> PackedByteArray:
	var secret := sha512(key_seed).slice(0, 32)
	secret[0] &= 248
	secret[31] &= 127
	secret[31] |= 64
	return secret


static func _reduced(s: PackedByteArray) -> bool:
	for i in range(31, -1, -1):
		if s[i] != L[i]:
			return s[i] < L[i]
	return false


static func _reduce(digest: PackedByteArray) -> PackedByteArray:
	var wide := PackedInt64Array()
	wide.resize(64)
	for i in 64:
		wide[i] = digest[i]
	return _modulo(wide)


static func _modulo(x: PackedInt64Array) -> PackedByteArray:
	var carry := 0
	for i in range(63, 31, -1):
		carry = 0
		for j in range(i - 32, i - 12):
			x[j] += carry - 16 * x[i] * L[j - (i - 32)]
			carry = (x[j] + 128) >> 8
			x[j] -= carry << 8
		x[i - 12] += carry
		x[i] = 0
	carry = 0
	for j in 32:
		x[j] += carry - (x[31] >> 4) * L[j]
		carry = x[j] >> 8
		x[j] &= 255
	for j in 32:
		x[j] -= carry * L[j]
	var result := PackedByteArray()
	result.resize(32)
	for i in 32:
		x[i + 1] += x[i] >> 8
		result[i] = x[i] & 255
	return result


static func _carry(value: PackedInt64Array) -> PackedInt64Array:
	for i in 16:
		var carry := (value[i] + 0x10000) >> 16
		value[i] -= (carry - 1) << 16
		if i < 15:
			value[i + 1] += carry - 1
		else:
			value[0] += 38 * (carry - 1)
	return value


static func _sum(a: PackedInt64Array, b: PackedInt64Array) -> PackedInt64Array:
	for i in 16:
		a[i] += b[i]
	return a


static func _subtract(a: PackedInt64Array, b: PackedInt64Array) -> PackedInt64Array:
	for i in 16:
		a[i] -= b[i]
	return a


static func _times(a: PackedInt64Array, b: PackedInt64Array) -> PackedInt64Array:
	var wide := PackedInt64Array()
	wide.resize(31)
	for i in 16:
		var x := a[i]
		for j in 16:
			wide[i + j] += x * b[j]
	for i in 15:
		wide[i] += 38 * wide[i + 16]
	wide.resize(16)
	return _carry(_carry(wide))


static func _power(value: PackedInt64Array, start: int, skip: Array[int]) -> PackedInt64Array:
	var result := value.duplicate()
	for i in range(start, -1, -1):
		result = _times(result, result)
		if i not in skip:
			result = _times(result, value)
	return result


static func _pack_field(value: PackedInt64Array) -> PackedByteArray:
	var t := _carry(_carry(_carry(value.duplicate())))
	var m := PackedInt64Array()
	m.resize(16)
	for round in 2:
		m[0] = t[0] - 0xffed
		for i in range(1, 15):
			m[i] = t[i] - 0xffff - ((m[i - 1] >> 16) & 1)
			m[i - 1] &= 0xffff
		m[15] = t[15] - 0x7fff - ((m[14] >> 16) & 1)
		m[14] &= 0xffff
		if (m[15] >> 16) & 1 == 0:
			t = m.duplicate()
	var result := PackedByteArray()
	for limb in t:
		result.append(limb & 0xff)
		result.append((limb >> 8) & 0xff)
	return result


static func _point(x: PackedInt64Array, y: PackedInt64Array) -> Array[PackedInt64Array]:
	return [x, y, PackedInt64Array(ONE), _times(x, y)]


static func _add(p: Array[PackedInt64Array], q: Array[PackedInt64Array]) -> Array[PackedInt64Array]:
	var a := _times(_subtract(p[1].duplicate(), p[0]), _subtract(q[1].duplicate(), q[0]))
	var b := _times(_sum(p[0].duplicate(), p[1]), _sum(q[0].duplicate(), q[1]))
	var c := _times(_times(p[3], q[3]), PackedInt64Array(D2))
	var d := _times(p[2], q[2])
	d = _sum(d.duplicate(), d)
	var e := _subtract(b.duplicate(), a)
	var f := _subtract(d.duplicate(), c)
	var g := _sum(d, c)
	var h := _sum(b, a)
	return [_times(e, f), _times(h, g), _times(g, f), _times(e, h)]


static func _multiply(point: Array[PackedInt64Array], scalar: PackedByteArray) -> Array[PackedInt64Array]:
	var p: Array[PackedInt64Array] = [PackedInt64Array(ZERO), PackedInt64Array(ONE), PackedInt64Array(ONE), PackedInt64Array(ZERO)]
	var q := point
	for i in range(255, -1, -1):
		var sum := _add(p, q)
		if (scalar[i >> 3] >> (i & 7)) & 1:
			q = _add(q, q)
			p = sum
		else:
			p = _add(p, p)
			q = sum
	return p


static func _multiply_base(scalar: PackedByteArray) -> Array[PackedInt64Array]:
	return _multiply(_point(PackedInt64Array(X), PackedInt64Array(Y)), scalar)


static func _pack(p: Array[PackedInt64Array]) -> PackedByteArray:
	var inverse := _power(p[2], 253, [2, 4])
	var result := _pack_field(_times(p[1], inverse))
	result[31] ^= (_pack_field(_times(p[0], inverse))[0] & 1) << 7
	return result


static func _unpack_negative(key: PackedByteArray) -> Array[PackedInt64Array]:
	var y := PackedInt64Array()
	for i in 16:
		y.append(key[2 * i] | (key[2 * i + 1] << 8))
	y[15] &= 0x7fff
	var one := PackedInt64Array(ONE)
	var square := _times(y, y)
	var numerator := _subtract(square.duplicate(), one)
	var denominator := _sum(_times(square, PackedInt64Array(D)), one)
	var second := _times(denominator, denominator)
	var sixth := _times(_times(second, second), second)
	var t := _power(_times(_times(sixth, numerator), denominator), 250, [1])
	t = _times(_times(_times(t, numerator), denominator), denominator)
	var x := _times(t, denominator)
	var expected := _pack_field(numerator)
	if _pack_field(_times(_times(x, x), denominator)) != expected:
		x = _times(x, PackedInt64Array(ROOT))
	if _pack_field(_times(_times(x, x), denominator)) != expected:
		return []
	if _pack_field(x)[0] & 1 == key[31] >> 7:
		x = _subtract(PackedInt64Array(ZERO), x)
	return _point(x, y)
