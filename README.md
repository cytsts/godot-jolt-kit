# Godot Jolt Kit

[![Testes](https://github.com/cytsts/godot-jolt-kit/actions/workflows/tests.yml/badge.svg)](https://github.com/cytsts/godot-jolt-kit/actions/workflows/tests.yml)
[![Licença: MIT](https://img.shields.io/badge/licen%C3%A7a-MIT-blue.svg)](LICENSE)

Addon **plug-and-play** para usar o **Jolt Physics nativo do Godot 4.7+** em qualquer projeto 3D, com um FPS de demonstração como prova de conceito.

Repositório público: <https://github.com/cytsts/godot-jolt-kit>

![Preview do FPS demo](docs/preview.png)

O Jolt já vem embutido no Godot 4.7. Este kit não é uma GDExtension: ele configura o motor correto, valida em runtime, oferece um dock no editor e uma API GDScript simples para checar se o Jolt está realmente ativo.

## O que está incluído

- `addons/jolt_kit` — addon reutilizável:
  - ativa `physics/3d/physics_engine = "Jolt Physics"`;
  - dock com status do servidor `JoltPhysicsServer3D`;
  - preset estável para pilhas (60 Hz, 12 velocity steps, 4 position steps);
  - editor de `project.godot` que preserva comentários e outros plugins;
  - API runtime `JoltKit`.
- `demo/` — FPS com arena, rampa, 50 caixas empilhadas, caixas de papelão e madeira, barris e bolas caindo; tiro hitscan com impulso, tracer, faíscas e recuo.
- `tools/install.sh` — instala o addon em outro projeto e habilita o plugin.
- `tools/package.sh` — gera o zip do addon em `dist/`.
- `tests/run_tests.sh` — suíte headless com prova de física real.

## Requisitos

- Godot **4.7 ou mais novo**. Validado no **Godot 4.7.2**; o CI roda a suíte nessa versão.
- Para o demo e os scripts de instalação: Bash e Python 3 no Linux/macOS. O zip e a instalação manual funcionam em qualquer sistema.
- Não é necessário compilar nada nem instalar GDExtension.

## Rodar o demo

```bash
GODOT_BIN=/caminho/para/Godot_v4.7.2-stable_linux.x86_64
"$GODOT_BIN" --path /caminho/para/godot-jolt-kit
```

Controles:

| Tecla | Ação |
|---|---|
| WASD | mover |
| Mouse | olhar |
| Clique esquerdo | atirar projéteis |
| Shift | correr |
| Espaço | pular |
| T | soltar uma nova onda de caixas, barris e bolas |
| R | resetar a arena |
| Esc | liberar o mouse |

No HUD, o painel esquerdo mostra o motor configurado, o status do `JoltPhysicsServer3D` e os passos de simulação. O painel direito mostra os FPS.

Para regerar o preview:

```bash
"$GODOT_BIN" --path . -- --capture="$PWD/docs/preview.png" --exposure=1.6
```

## Instalar em outro projeto Godot

### Opção 1 — script (recomendada)

Com o projeto de destino fechado:

```bash
./tools/install.sh /caminho/do/outro-projeto
```

O script:

1. copia `addons/jolt_kit` para o destino;
2. define `physics/3d/physics_engine="Jolt Physics"`;
3. habilita `res://addons/jolt_kit/plugin.cfg` em `[editor_plugins]`, mantendo os plugins que já existiam;
4. preserva comentários e o restante do `project.godot`.

Opções:

```bash
./tools/install.sh /caminho/do/projeto --link         # symlink em vez de copiar (desenvolvimento)
./tools/install.sh /caminho/do/projeto --force        # substitui addons/jolt_kit existente
./tools/install.sh /caminho/do/projeto --keep-engine  # não mexe no motor de física
```

Depois abra o projeto no Godot. Se o editor já estava aberto, feche sem salvar e reabra.

### Opção 2 — zip

Baixe o zip na [release mais recente](https://github.com/cytsts/godot-jolt-kit/releases) e extraia na raiz do projeto:

```bash
unzip jolt-kit-1.0.0.zip -d /caminho/do/projeto
```

Ou gere localmente:

```bash
./tools/package.sh
unzip dist/jolt-kit-1.0.0.zip -d /caminho/do/projeto
```

Depois ative **Jolt Kit** em **Projeto > Configurações do Projeto > Plugins** e reinicie o editor.

### Opção 3 — manual / git

Copie a pasta `addons/jolt_kit` para `res://addons/` do seu projeto, ative o plugin e reinicie o editor. Para versionar o kit junto do projeto:

```bash
git clone https://github.com/cytsts/godot-jolt-kit.git /tmp/godot-jolt-kit
/tmp/godot-jolt-kit/tools/install.sh /caminho/do/projeto
```

Ou como submódulo, copiando o addon a partir dele:

```bash
git submodule add https://github.com/cytsts/godot-jolt-kit.git third_party/godot-jolt-kit
third_party/godot-jolt-kit/tools/install.sh .
```

## Usar a API no seu jogo

```gdscript
if JoltKit.is_active():
	print("Jolt Physics ativo")

if not JoltKit.require_active():
	return

print("Motor configurado: ", JoltKit.configured_engine())
print("Status: ", JoltKit.engine_status())
```

- `JoltKit.is_active()` retorna `true` quando o servidor `JoltPhysicsServer3D` está carregado.
- `JoltKit.is_configured()` verifica apenas o valor em `project.godot`.
- `JoltKit.require_active()` registra um erro claro e retorna `false` se o Jolt não estiver ativo.

## Como o kit funciona

- A seleção do motor é feita pela configuração nativa `physics/3d/physics_engine`; o valor aceito no Godot 4.7 é `"Jolt Physics"`.
- A detecção em runtime usa `ClassDB.class_exists("JoltPhysicsServer3D")`, que só é verdadeiro quando o servidor Jolt foi carregado.
- Trocar o motor exige reiniciar o editor/jogo: o servidor de física é inicializado antes dos scripts.
- O editor de `project.godot` trabalha no texto do arquivo em vez de usar `ProjectSettings.save()`, para não apagar comentários.

## Testes

```bash
./tests/run_tests.sh
```

O CI roda a mesma suíte no **Godot 4.7.2**. Localmente, a suíte valida:

- parse de todos os scripts do addon e do demo;
- `JoltPhysicsServer3D` carregado e configuração `Jolt Physics`;
- edição de `project.godot` preservando comentários, inclusive criando a seção `[physics]` quando ausente;
- carregamento da cena do FPS e colisor do player no servidor físico;
- estabilidade da pirâmide de 50 caixas após 3 segundos de simulação;
- movimento do player via input real;
- tiro hitscan com impulso físico, tracer e faíscas;
- onda de 30 objetos (8 papelão, 6 madeira, 4 barris, 12 bolas) caindo por gravidade;
- HUD mostrando o status do Jolt e a GPU.

Exemplo de saída real:

```text
PASS  JoltPhysicsServer3D está carregado
PASS  pirâmide não colapsou (topo y=3.43)
PASS  player andou pelo input real (2.65 m)
PASS  tiro aplicou impulso físico
PASS  onda criou 30 objetos
JOLT_KIT_TEST_OK
TESTES OK
```

## Estrutura

```text
godot-jolt-kit/
├── addons/jolt_kit/       # addon reutilizável
│   ├── plugin.cfg
│   ├── plugin.gd
│   ├── jolt_kit.gd        # API runtime
│   ├── jolt_project_file.gd
│   └── ui/jolt_status_dock.gd
├── demo/                  # FPS de prova de conceito
├── tests/                 # suíte headless
├── tools/                 # install.sh, install.py, package.sh
├── docs/preview.png
├── project.godot
└── README.md
```

## Limitações

- O addon é para **física 3D**. O Jolt do Godot não substitui o motor 2D.
- O kit requer Godot 4.7+; versões anteriores não são testadas.
- O preset estável privilegia pilhas e contatos; ajuste os passos se o seu jogo precisar de mais desempenho.
- O demo não usa assets externos: as formas e materiais são gerados em GDScript.

## Licença

MIT. Veja [LICENSE](LICENSE).
