# Jolt Kit

Addon para Godot 4.4+ que ativa e valida o **Jolt Physics nativo** do engine.

## Instalação

1. Copie a pasta `jolt_kit` para `res://addons/` do seu projeto.
2. Abra **Projeto > Configurações do Projeto > Plugins** e ative **Jolt Kit**.
3. Reinicie o editor quando o plugin pedir.

O addon não substitui o Jolt: ele configura o motor nativo, oferece um dock de status e uma API de verificação em runtime.

## API

```gdscript
if JoltKit.is_active():
	print("JoltPhysicsServer3D carregado")

if not JoltKit.require_active():
	return

print(JoltKit.configured_engine())
```

## Dock

- Mostra se o servidor `JoltPhysicsServer3D` está carregado.
- Ativa o Jolt em projetos que ainda usam GodotPhysics.
- Aplica um preset estável (60 Hz, 12 velocity steps, 4 position steps).
- Edita `project.godot` preservando comentários.

## Requisitos

- Godot 4.4 ou mais novo (Jolt embutido).
- Para Godot 4.0–4.3, use a extensão GDExtension [godot-jolt](https://github.com/godot-jolt/godot-jolt) em vez deste addon.
