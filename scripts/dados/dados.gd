extends Node
## Autoload com o catálogo da sessão. Carregado uma vez; só leitura.

var catalogo: Catalogo


func _init() -> void:
	recarregar()


func recarregar(caminho: String = Catalogo.CAMINHO_PADRAO) -> void:
	catalogo = Catalogo.carregar(caminho)
	if not catalogo.valido():
		for e in catalogo.erros:
			push_error("Catálogo: " + e)
