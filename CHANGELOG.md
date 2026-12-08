# Changelog

## [Unreleased]

### Alterado

- Demo agora solta caixas de papelão, caixas de madeira, barris e bolas ao abrir a cena, com nova onda pela tecla T.
- Tiro passou de projétil lento para hitscan com impulso físico, tracer, faíscas e recuo.
- HUD mostra GPU, API gráfica e contagem de objetos.
- Requisito e CI ajustados para Godot 4.7+ (4.7.2).

## [1.0.0] - 2026-12-08

### Adicionado

- Addon `jolt_kit` para ativar e validar o Jolt Physics nativo do Godot.
- Dock no editor com status do `JoltPhysicsServer3D`, ativação e preset estável.
- API runtime `JoltKit` (`is_active`, `is_configured`, `require_active`, `engine_status`).
- Editor de `project.godot` que preserva comentários e plugins existentes.
- FPS de demonstração com arena, rampa e 50 caixas empilhadas.
- Instalador `tools/install.sh` para outros projetos Godot.
- Empacotador `tools/package.sh` para gerar o zip do addon.
- Suíte headless cobrindo Jolt ativo, física real, movimento, tiro e configuração.
- CI em GitHub Actions para Godot 4.7.2.
- Workflow de release para tags `v*`.

### Validado

- Godot 4.7.2 stable, com a suíte headless completa.
- Instalação em um projeto Godot limpo via `tools/install.sh`, com Jolt ativo no destino.
- Preview do demo em Vulkan na RTX 3070.
