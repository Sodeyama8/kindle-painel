# Kindle Painel — relógio, clima animado e cotações

Transforma um Kindle com jailbreak em um painel sempre ligado com **hora**, **data**, **clima com ícone animado**, **dólar** e **bitcoin**.

<img src="docs/previa.png" width="360" alt="Prévia da tela do painel">

- Hora grande, atualizada a cada minuto
- Clima da sua cidade ([Open-Meteo](https://open-meteo.com), grátis, sem cadastro): temperatura, condição, mínima/máxima, umidade e vento
- Ícone animado conforme o clima: sol girando, chuva caindo, nuvens se movendo, raio piscando, neblina, vento, lua e estrelas à noite
- Dólar em reais ([AwesomeAPI](https://docs.awesomeapi.com.br)) e BTC em dólares ([CoinGecko](https://www.coingecko.com), com a Binance como reserva), com variação
- Não deixa o Kindle entrar em descanso; sai com um toque no botão liga/desligar
- Liga sozinho depois de reiniciar (opcional)
- Tudo roda no próprio Kindle: não precisa de computador ou servidor ligado

<img src="docs/icones.png" width="420" alt="Os quadros de cada ícone animado">

> Testado em um **Kindle Paperwhite 4 (10ª geração)** com firmware **5.17.1**. Outros modelos com tela de 1072×1448 devem funcionar; telas diferentes podem precisar de ajuste nas posições (`IX`, `IY` e os valores de `top` em `draw()`).

---

## ⚠️ Antes de começar

- Jailbreak tira a garantia e tem risco (raro) de travar o aparelho. Faça por sua conta.
- **Ligue o Modo avião antes de tudo** e mantenha até o bloqueio de atualizações: se o Kindle se atualizar sozinho, o jailbreak pode deixar de ser possível.
- Este projeto **não** inclui os arquivos de jailbreak/KUAL/MRPI — baixe sempre dos sites oficiais indicados abaixo.

## 1. Jailbreak, KUAL e MRPI

Siga o guia oficial do **[kindlemodding.org](https://kindlemodding.org)**:

1. Use o [Jailbreak Wizard](https://kindlemodding.org/jailbreak-wizard.html) para confirmar o método do seu modelo/firmware. Para o PW4 em 5.17.1 o método é o **[WinterBreak](https://kindlemodding.org/jailbreaking/WinterBreak/)** (não funciona a partir do 5.18.1).
2. Depois do jailbreak, instale o **KUAL** (pacote [PEKI](https://github.com/KindleTweaks/PEKI)) e o **MRPI**, conforme a página [Installing KUAL & MRPI](https://kindlemodding.org/jailbreaking/Legacy/post-jailbreak/installing-kual-mrpi/).
3. O jailbreak cria a ferramenta `fbink` em `/mnt/us/libkh/bin/fbink`, que o painel usa para desenhar na tela.

### Bloquear atualizações automáticas (recomendado)

O WinterBreak já deveria bloquear, mas para garantir use a extensão **renameotabin** ([página](https://kindlemodding.org/jailbreaking/Legacy/post-jailbreak/disable-ota.html)): KUAL → *Rename OTA binaries* → *Rename*.

> Dica: se a opção não reiniciar o Kindle, troque no `menu.json` dela `"action": "bin/rename.sh"` por `"action": "/bin/sh", "params": "/mnt/us/extensions/renameotabin/bin/rename.sh"`.

**Antes de atualizar ou restaurar o Kindle de fábrica**, rode KUAL → *Rename OTA binaries* → *Restore*.

## 2. Instalar o painel

1. Baixe este repositório (botão **Code → Download ZIP**) e descompacte no computador.
2. Conecte o Kindle (em modo avião) e copie a pasta `extensions/painel` para a pasta `extensions` do Kindle.
   O resultado deve ser `Kindle/extensions/painel/bin/painel.sh` etc.
3. Na pasta `painel`, copie `config.sh.example` para **`config.sh`** e coloque a sua cidade (latitude, longitude, nome e fuso).
4. Ejete o Kindle, desligue o modo avião, conecte no Wi‑Fi e deixe no carregador.
5. Abra **KUAL → Painel Relogio → Ligar painel**.

> ⚠️ Os scripts precisam ter quebra de linha **LF** (padrão Linux). Se editar no Windows, use um editor que preserve LF (VS Code, Notepad++). O `.gitattributes` já cuida disso ao clonar com git.

## 3. Uso

| Ação | Como |
|---|---|
| Ligar o painel | KUAL → Painel Relogio → **Ligar painel** |
| Sair do painel | Um toque no **botão liga/desligar** (o Kindle entra em descanso; ao acordar volta ao normal) |
| Ligar sozinho ao reiniciar | KUAL → Painel Relogio → **Ativar inicio automatico** (liga ~2 min depois do boot) |
| Parar de ligar sozinho | KUAL → Painel Relogio → **Desativar inicio automatico**, ou crie um arquivo vazio `NO_AUTOSTART` na pasta `painel` |
| Se algo travar | Segure o botão liga/desligar ~40 s para reiniciar |

**Bateria:** com o painel ligado o Kindle não descansa e a tela muda a cada segundo (animação). Deixe no carregador. Para gastar menos, use `ANIMAR=0` no `config.sh`.

## 4. Configuração (`config.sh`)

| Variável | Padrão | O que faz |
|---|---|---|
| `LAT`, `LON`, `CIDADE` | São Paulo | Local do clima e nome no rodapé |
| `FUSO_POSIX`, `FUSO_API` | Brasília | Fuso da hora e da previsão (exemplos no arquivo) |
| `MOSTRAR_DOLAR`, `MOSTRAR_BTC` | `1` | Mostra (1) ou esconde (0) cada cotação |
| `WEATHER_EVERY` | `1800` | Segundos entre buscas de clima |
| `COTACAO_EVERY` | `600` | Segundos entre cotações |
| `ANIMAR` | `1` | Ícone animado (1) ou parado (0) |

## 5. Problemas comuns

O painel grava um registro em `extensions/painel/painel.log` — conecte o Kindle no PC e abra esse arquivo.

| Sintoma | Causa / solução |
|---|---|
| Entra em descanso depois de ~10 min | O sistema desfaz o "não descansar"; o script já reafirma a cada minuto. Confira se está usando a versão atual. |
| Painel aparece e some logo após reiniciar | A interface do Kindle sobe duas vezes no boot; o início automático já espera 2 min e dispara uma só vez. Reative em KUAL → *Ativar inicio automatico* após atualizar os arquivos. |
| Restos do menu do KUAL na tela | O painel redesenha a tela inteira nos primeiros minutos; se persistir, reinicie o Kindle. |
| "Ligar painel" não muda nada | Uma cópia antiga ficou rodando: reinicie o Kindle (o `start.sh` atual já encerra cópias antigas). |
| Sem ícone | No log, `imagem=0` indica que o `fbink` não aceitou PNG. |
| "Sem dados do clima" / cotação some | Sem internet; o painel tenta de novo a cada 90 s. |
| Não conecta no PC com o painel ligado | Saia do painel (botão liga/desligar) antes de plugar o cabo. |

## 6. Estrutura

```
extensions/painel/
├── bin/
│   ├── painel.sh          # o painel (loop principal)
│   ├── start.sh / stop.sh # ligar / desligar
│   └── autostart_on.sh / autostart_off.sh
├── icons/                 # 10 ícones × 4 quadros (360×360 PNG)
├── config.sh.example      # copie para config.sh
├── painel-autostart.conf  # tarefa upstart copiada para /etc/upstart/painel.conf
├── menu.json, config.xml  # menu do KUAL
tools/gen_icons.ps1        # gera os ícones (Windows PowerShell)
```

Para redesenhar os ícones no Windows:

```powershell
powershell -ExecutionPolicy Bypass -File tools\gen_icons.ps1 -Out extensions\painel\icons
```

## Créditos

- Jailbreak WinterBreak, guias e ferramentas: [KindleModding](https://kindlemodding.org) e colaboradores
- [FBInk](https://github.com/NiLuJe/FBInk) (NiLuJe), KUAL e MRPI: comunidade MobileRead
- Dados: [Open-Meteo](https://open-meteo.com), [AwesomeAPI](https://docs.awesomeapi.com.br), [CoinGecko](https://www.coingecko.com), [Binance](https://www.binance.com)

Licença: [MIT](LICENSE).
