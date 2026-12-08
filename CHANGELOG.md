# Changelog

## [1.0.0] - 2026-12-08

### Adicionado

- Addon `jolt_kit` para ativar e validar o Jolt Physics nativo do Godot.
- Dock no editor com status do `JoltPhysicsServer3D`, ativação e preset estável.
- API runtime `JoltKit` (`is_active`, `is_configured`, `require_active`, `engine_status`).
- Editor de `project.godot` que preserva comentários e plugins existentes.
- FPS de demonstração com arena, rampa, 50 caixas empilhadas e projéteis.
- Instalador `tools/install.sh` para outros projetos Godot.
- Empacotador `tools/package.sh` para gerar o zip do addon.
- Suíte headless cobrindo Jolt ativo, física real, movimento, tiro e configuração.
- CI em GitHub Actions para Godot 4.4.1 (mínimo) e 4.7.2 (atual).
- Workflow de release para tags `v*`.

### Validado

- Godot 4.4.1 stable e Godot 4.7.2 stable, ambos com a suíte headless completa.
- Instalação em um projeto Godot limpo via `tools/install.sh`, com Jolt ativo no destino.
- Preview do demo em Vulkan na RTX 3070.
