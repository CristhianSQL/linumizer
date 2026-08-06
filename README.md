# Linumizer

Painel de tweaks e otimização para Linux, estilo TUI, inspirado no [Chris Titus Tech WinUtil](https://github.com/ChrisTitusTech/winutil) — só que focado em **tweaks de sistema**, multi-distro, sem instalador pesado.

Exclusivo da comunidade Linumizer (Discord): https://discord.gg/7ybacwsWMH

## Instalação

```bash
curl -fsSL https://linumizer.exemplo/install.sh | bash
```

Ou manualmente:

```bash
git clone https://github.com/SEU_USUARIO/linumizer.git
cd linumizer
chmod +x install.sh
./install.sh
```

Depois de instalado, rode:

```bash
linumizer
```

## Requisitos

- Bash >= 5.0
- `gum` (preferencial) ou `whiptail` (fallback automático)
- `sudo` configurado para o seu usuário (necessário só para os tweaks que exigem, nunca para rodar o script inteiro)

Distros suportadas oficialmente: Arch/Manjaro/EndeavourOS, Debian/Ubuntu/Mint/Pop!_OS, Fedora/Nobara, openSUSE. Outras distros caem em "modo genérico" com tweaks não dependentes de gerenciador de pacotes.

## Estrutura do projeto

```
linumizer/
├── install.sh
├── linumizer.sh
├── lib/
│   ├── detect_distro.sh
│   ├── ui.sh
│   ├── logger.sh
│   └── backup.sh
├── modules/
│   ├── kernel_tweaks.sh
│   ├── cleanup_tweaks.sh
│   ├── network_tweaks.sh
│   ├── boot_tweaks.sh
│   ├── memory_swap_tweaks.sh
│   ├── gpu_cpu_tweaks.sh
│   ├── filesystem_tweaks.sh
│   └── desktop_tweaks.sh
├── README.md
└── VERSION
```

## Segurança

- Nenhum tweak é aplicado sem confirmação explícita
- Todo arquivo de configuração alterado é primeiro copiado para `~/.linumizer/backups/`
- Todas as ações ficam registradas em `~/.linumizer/logs/linumizer.log`
- O script nunca deve ser executado inteiro como root — apenas comandos pontuais usam `sudo`

## Como contribuir com um novo módulo

1. Crie `modules/nome_do_modulo.sh` seguindo o padrão dos módulos existentes:
   - Uma função `_nm_algo()` para lógica interna (prefixo curto do módulo)
   - Uma função `nome_do_modulo_menu()` como ponto de entrada, usando `ui_menu`
   - Cada tweak deve: mostrar estado atual → confirmar com `ui_confirm` → fazer `backup_file` antes de alterar → aplicar → `log_action`
2. Adicione `source "$LINUMIZER_DIR/modules/nome_do_modulo.sh"` em `linumizer.sh`
3. Adicione a entrada correspondente no menu principal

## Licença

Defina a licença do projeto aqui (ex: MIT) antes de publicar.
