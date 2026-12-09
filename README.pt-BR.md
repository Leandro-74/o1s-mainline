<h1 align="center">o1s-mainline</h1>

<p align="center">
  Porte do Linux mainline (7.3-rc5) para o Samsung Galaxy S21 (SM-G991B, Exynos 2100, codinome <code>o1s</code>), rodando Arch Linux ARM e GNOME nativamente no armazenamento UFS.
</p>

<p align="center">
  <a href="https://github.com/Leandro-74/o1s-mainline">English</a> | <a href="README.pt-BR.md">Português</a>
</p>

> ⚠️ Bring-up experimental de hardware. Grave apenas a partição `boot`. Nunca escreva em `sboot`, `pit`, `modem`, `efs`, `sec_efs` ou `cpefs`.

## Sobre

Este projeto leva Linux mainline bare-metal ao Samsung Galaxy S21 (`SM-G991B`, `o1s`) para que o aparelho funcione como desktop portátil ou servidor Linux. Ele é derivado do [t2s-mainline-linux](https://github.com/jimmycarles9991-glitch/t2s-mainline-linux) para o Galaxy S21+ (`SM-G996B`) e adapta a árvore de dispositivos, os reguladores de energia e as ferramentas de compilação para o `o1s`.

## Recursos

- Iniciar Linux mainline `7.3-rc5` nativamente via stub AArch64 empacotado na partição `boot`
- Rodar gráficos Wayland acelerados por GPU na Mali-G78 usando Panfrost e Mesa
- Usar o armazenamento interno UFS 3.1 nativamente (`/dev/sda34`) sem camada Android
- Enviar vídeo para monitores externos via USB-C DisplayPort Alt Mode
- Conectar por Wi-Fi (BCM4375B1 PCIe), Bluetooth (BCM4375B1 UART), USB-C OTG host e USB Ethernet/SSH
- Monitorar bateria, carregamento USB-PD, zonas térmicas, brilho de tela (`s6e3fab-bl`), botões e lanterna LED traseira

## Requisitos

- Samsung Galaxy S21 (`SM-G991B`, Exynos 2100) com bootloader desbloqueado
- Host de compilação Arch Linux `x86_64` com `aarch64-linux-gnu-gcc`, `clang`, `lld`, `dtc`, `bc`, `bison`, `flex`, `openssl`, `pahole`, `xz`, `python3`, `adb` e `heimdall`
- Backup limpo de uma imagem `boot.img` do seu próprio aparelho
- Firmwares proprietários de Wi-Fi, Bluetooth e touchscreen extraídos do seu próprio aparelho (veja [`firmware/README.md`](firmware/README.md))

## Instalação

```bash
git clone https://github.com/Leandro-74/o1s-mainline.git
cd o1s-mainline
git clone --depth 1 --revision e767a4ea70a3992c37ed604157d32f0dfbf9b1e3 https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git linux
```

Coloque um binário estático `aarch64` do `busybox` em `artifacts/busybox` e os firmwares do seu aparelho em `firmware/`, conforme descrito em [`firmware/README.md`](firmware/README.md).

## Uso

Compile a imagem do kernel (`Image`), a árvore de dispositivos (`exynos2100-o1s.dtb`) e a imagem de boot:

```bash
STOCK=/caminho/para/boot-stock.img ./tools/build.sh
```

Grave apenas a partição `boot` no Modo Download:

```bash
sudo heimdall flash --BOOT artifacts/boot-o1s-mainline.img
```

### Primeiro uso

1. Ligue o aparelho conectado via USB ao computador host.
2. Configure a interface USB Ethernet no host com `10.21.0.1/24` e NAT.
3. Envie `ArchLinuxARM-aarch64-latest.tar.gz` para `10.21.0.2:2324` para um boot seguro em `tmpfs`, ou formate `/dev/sda34` em `ext4` com um rootfs Arch Linux ARM para boot nativo persistente.
4. Conecte via `ssh root@10.21.0.2`.

## Estrutura do projeto

```text
o1s-mainline/
├── bootloader/       # Stub de boot AArch64 e empacotador de imagem Android boot
├── docs/             # Documentação do projeto (comece em docs/INDEX.md)
├── firmware/         # Instruções para firmwares extraídos do aparelho (sem blobs)
├── kernel/           # Patches Exynos 2100, fragmentos de config, drivers e DTS o1s
├── mesa/             # Script de patch Panfrost Mali-G78
├── rootfs/           # PID 1 do initramfs e script de montagem do rootfs
├── tools/            # Scripts de build e flash
├── CHANGELOG.md
├── LICENSE
├── README.md
└── README.pt-BR.md
```

## Como funciona

O S-Boot da Samsung inicializa a DRAM e o painel AMOLED `s6e3fab` e carrega a partição `boot`. O payload `bootloader/stub.bin` desmascara o trigger de hardware do DECON e transfere a execução para o kernel mainline `aarch64` com `exynos2100-o1s.dtb`. Veja [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) e [`docs/STATUS.md`](docs/STATUS.md) para detalhes de hardware e status atual do porte.

## Contribuindo

Encontrou um bug ou tem uma ideia? Abra uma [issue](https://github.com/Leandro-74/o1s-mainline/issues) ou envie um pull request.

## Licença

Este projeto está licenciado sob a licença GPL-2.0. Veja o arquivo [LICENSE](LICENSE) para mais detalhes.
