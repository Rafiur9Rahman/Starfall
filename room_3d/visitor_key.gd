extends RefCounted
## A trusted-network profile keeps its private key on that computer.
## The host saves only a fingerprint. Display names and P2–P4 can change.
const KEY_PATH := "user://starfall_visitor.key"
const LAST_PATH := "user://starfall_last_host.cfg"
const KEY_BITS := 2048
const NONCE_BYTES := 32
const MAX_PEM_LENGTH := 1024
const HASH := HashingContext.HASH_SHA256
const PURPOSE := "Starfall co-op visit v1/"
var _key: CryptoKey

func prepare() -> bool:
	if _key:
		return true
	var key := CryptoKey.new()
	if FileAccess.file_exists(KEY_PATH):
		if key.load(KEY_PATH) != OK or key.is_public_only():
			return false
	else:
		key = Crypto.new().generate_rsa(KEY_BITS)
		if not key or key.save(KEY_PATH+".tmp") != OK:
			return false
		if DirAccess.rename_absolute(KEY_PATH+".tmp",KEY_PATH) != OK:
			return false
	_key = key
	return true

func public_key() -> String:
	return _key.save_to_string(true)

static func challenge() -> PackedByteArray:
	return Crypto.new().generate_random_bytes(NONCE_BYTES)

static func _digest(nonce: PackedByteArray) -> PackedByteArray:
	return (PURPOSE+nonce.hex_encode()).sha256_buffer()

func sign_challenge(nonce: PackedByteArray) -> PackedByteArray:
	if not _key or nonce.size() != NONCE_BYTES:
		return PackedByteArray()
	return Crypto.new().sign(HASH,_digest(nonce),_key)

static func identify(nonce: PackedByteArray, pem: String, signature: PackedByteArray) -> String:
	if nonce.size() != NONCE_BYTES or pem.length() > MAX_PEM_LENGTH or (
			not pem.begins_with("-----BEGIN PUBLIC KEY-----") or signature.size() != KEY_BITS/8):
		return ""
	var public := CryptoKey.new()
	if public.load_from_string(pem,true) != OK or not Crypto.new().verify(HASH,_digest(nonce),signature,public):
		return ""
	return public.save_to_string(true).sha256_text()

static func last_host() -> String:
	var settings := ConfigFile.new()
	if FileAccess.file_exists(LAST_PATH) and settings.load(LAST_PATH) == OK:
		var ip = settings.get_value("visit","host","")
		if ip is String and ip.is_valid_ip_address() and not ip.contains(":"):
			return ip
	return ""

static func remember(ip: String) -> Error:
	var settings := ConfigFile.new()
	settings.set_value("visit","host",ip)
	return settings.save(LAST_PATH)
