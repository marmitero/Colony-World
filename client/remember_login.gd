extends RefCounted
## Windows stores an opaque DPAPI blob tied to the current OS account.
## The secret travels through a pipe, never through the child command line.

const FILE="user://remember-login.dat"

static func save(email:String,password:String,config:ConfigFile)->bool:
	if OS.get_name()!="Windows":
		config.set_value("login","email",email)
		return config.save("user://settings.cfg")==OK
	var clear:=JSON.stringify({"email":email,"password":password})
	var protected_data:=windows_dpapi(Marshalls.utf8_to_base64(clear),true)
	if protected_data.is_empty():return false
	var file:=FileAccess.open(FILE,FileAccess.WRITE)
	if file==null:return false
	var saved:=file.store_string(protected_data)
	file.close()
	return saved

static func load_saved(config:ConfigFile)->Dictionary:
	if OS.get_name()!="Windows":
		var email:=String(config.get_value("login","email",""))
		return {} if email.is_empty() else {"email":email}
	if not FileAccess.file_exists(FILE):return {}
	var protected_data:=FileAccess.get_file_as_string(FILE).strip_edges()
	if protected_data.is_empty() or protected_data.length()>16384:return {}
	var clear:=windows_dpapi(protected_data,false)
	if clear.is_empty():return {}
	var value:Variant=JSON.parse_string(Marshalls.base64_to_utf8(clear))
	if not value is Dictionary:return {}
	return value

static func forget(config:ConfigFile)->bool:
	if FileAccess.file_exists(FILE) and DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))!=OK:
		return false
	if config.has_section_key("login","email"):
		config.erase_section_key("login","email")
		return config.save("user://settings.cfg")==OK
	return true

static func windows_dpapi(data:String,encrypt:bool)->String:
	var operation:="Protect" if encrypt else "Unprotect"
	var command:="$ErrorActionPreference='Stop'; try { Add-Type -AssemblyName System.Security; " 		+"$inputBytes=[Convert]::FromBase64String([Console]::ReadLine()); " 		+"$outputBytes=[Security.Cryptography.ProtectedData]::"+operation+"($inputBytes,$null,[Security.Cryptography.DataProtectionScope]::CurrentUser); " 		+"[Console]::WriteLine([Convert]::ToBase64String($outputBytes)) } catch { exit 1 }"
	var executable:=OS.get_environment("SystemRoot").path_join("System32/WindowsPowerShell/v1.0/powershell.exe")
	if not FileAccess.file_exists(executable):return ""
	var process:=OS.execute_with_pipe(executable,["-NoLogo","-NoProfile","-NonInteractive","-Command",command])
	if process.is_empty():return ""
	var pipe:FileAccess=process["stdio"]
	pipe.store_line(data)
	if pipe.get_error()!=OK:return ""
	return pipe.get_line().strip_edges()
