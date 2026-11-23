extends Node
## Calcula a posição dos encaixes do equipamento de uma criatura GLB (cena criada por criar_cena_glb.py) e grava
## no .tscn. Os encaixes ficam em pé no espaço do modelo (sem herdar a rotação do osso), acima e por fora de cada
## ombro (quadrúpede) ou no punho (bípede, com --corpo=bipede) e na frente do peito, com a criatura na pose de repouso:
##   godot --headless --path prototipo res://ferramentas/criaturas/ajustar_encaixes.tscn -- --id=cindravil

## Deslocamento a partir do osso, no espaço do modelo (x = direita da criatura, y = cima, -z = frente).
const DESLOCAMENTOS := {
	"quadrupede": {
		"OssoMaoDir": Vector3(0.20, 0.22, 0.0),
		"OssoMaoEsq": Vector3(-0.20, 0.22, 0.0),
		"OssoPeito": Vector3(0.0, -0.10, -0.25),
	},
	# O osso da mão começa no pulso: o encaixe desce até o punho.
	"bipede": {
		"OssoMaoDir": Vector3(0.0, -0.16, -0.04),
		"OssoMaoEsq": Vector3(0.0, -0.16, -0.04),
		"OssoPeito": Vector3(0.0, 0.0, -0.30),
	},
	# Raptor: braços curtos, então o equipamento de mão vai nos ombros.
	"raptor": {
		"OssoMaoDir": Vector3(0.16, 0.16, 0.0),
		"OssoMaoEsq": Vector3(-0.16, 0.16, 0.0),
		"OssoPeito": Vector3(0.0, -0.06, -0.22),
	},
	# Gorila: os punhos ficam no chão, então o equipamento de mão vai nos ombros.
	"gorila": {
		"OssoMaoDir": Vector3(0.20, 0.30, 0.0),
		"OssoMaoEsq": Vector3(-0.20, 0.30, 0.0),
		"OssoPeito": Vector3(0.0, -0.25, -0.35),
	},
	# Ave e serpente: o equipamento de mão vai na raiz das asas, por cima.
	"ave": {
		"OssoMaoDir": Vector3(0.10, 0.18, 0.0),
		"OssoMaoEsq": Vector3(-0.10, 0.18, 0.0),
		"OssoPeito": Vector3(0.0, -0.10, -0.25),
	},
	"serpente": {
		"OssoMaoDir": Vector3(0.10, 0.18, 0.0),
		"OssoMaoEsq": Vector3(-0.10, 0.18, 0.0),
		"OssoPeito": Vector3(0.0, -0.10, -0.25),
	},
	"mistico": {
		"OssoMaoDir": Vector3(0.0, -0.10, -0.04),
		"OssoMaoEsq": Vector3(0.0, -0.10, -0.04),
		"OssoPeito": Vector3(0.0, 0.0, -0.30),
	},
}


func _ready() -> void:
	var id := ""
	var corpo := "quadrupede"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--id="):
			id = arg.get_slice("=", 1)
		elif arg.begins_with("--corpo="):
			corpo = arg.get_slice("=", 1)
	var deslocamentos: Dictionary = DESLOCAMENTOS[corpo]
	var caminho := "res://cenas/monstros/%s.tscn" % id
	var modelo: Node3D = (load(caminho) as PackedScene).instantiate()
	add_child(modelo)
	await get_tree().process_frame
	(modelo.get_node("Animacoes") as AnimationTree).active = false
	var esqueleto := modelo.find_child("Skeleton3D", true, false) as Skeleton3D
	esqueleto.reset_bone_poses()
	await get_tree().process_frame
	await get_tree().process_frame
	var texto := FileAccess.get_file_as_string(caminho)
	for nome: String in deslocamentos:
		var osso := esqueleto.get_node(nome) as BoneAttachment3D
		var origem := modelo.global_transform.affine_inverse() * osso.global_position
		var alvo := modelo.global_transform * Transform3D(Basis.IDENTITY, origem + deslocamentos[nome])
		var local := osso.global_transform.affine_inverse() * alvo
		var encaixe := "Encaixe" + nome.trim_prefix("Osso")
		var cabecalho := '[node name="%s" type="Marker3D" parent="Malha/Esqueleto/Skeleton3D/%s"]\n' % [encaixe, nome]
		var inicio := texto.find(cabecalho)
		if inicio < 0:
			push_error("não achei o nó %s em %s" % [encaixe, caminho])
			get_tree().quit(1)
			return
		var fim := texto.find("\n\n", inicio)
		texto = texto.substr(0, inicio) + cabecalho + "transform = " + var_to_str(local) + texto.substr(fim)
		print("%s: %s (no modelo: %s)" % [encaixe, var_to_str(local), origem + deslocamentos[nome]])
	var arquivo := FileAccess.open(caminho, FileAccess.WRITE)
	arquivo.store_string(texto)
	arquivo.close()
	modelo.queue_free()
	get_tree().quit()
