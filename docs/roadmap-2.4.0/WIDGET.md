# Widget "Palavra do dia" (WidgetKit): plano técnico

Status: plano. Nada foi criado no projeto. `iosApp/project.yml`, `iosApp/Sources` e os entitlements não foram alterados por este documento.
Data: 2026-12-24.
Recomendação: não incluir na 2.4.0. O widget exige um target novo, um App ID novo, um App Group e um perfil de provisionamento novo, e nada disso pode ser compilado nesta máquina (ver seção 9). Planeje para a versão seguinte, salvo se o CI estiver verde e houver tempo para um ciclo completo de TestFlight.

## 1. O que o widget mostra

- Categoria da palavra do dia, o número de letras e o texto "Toque para jogar".
- A palavra não aparece. Mostrar a palavra estraga o desafio, e mostrar a dica estraga a dica paga do jogo (`HangmanEngine.revealCost`). Por isso o widget mostra só categoria e tamanho.
- Toque abre o app na Forca do dia, por `widgetURL` (seção 8).
- Sem configuração do usuário: `StaticConfiguration`, sem App Intents.
- Não mostra nada de progresso, nome ou pontuação na versão 1.

Tamanhos e famílias:

| Família | Onde aparece | Conteúdo |
|---|---|---|
| `systemSmall` | Tela inicial | Título "Palavra do dia", categoria e número de letras |
| `systemMedium` | Tela inicial | Igual ao small, com o nome do jogo e a frase de convite |
| `accessoryInline` | Tela bloqueada, acima do relógio | Uma linha: "Palavra do dia · categoria" |
| `accessoryRectangular` | Tela bloqueada, retângulo | Título, categoria e "N letras" |

Tela bloqueada: as famílias `accessory*` renderizam em uma cor só. Use `.widgetAccentable()` no que deve ficar em destaque e não dependa de cor. Use `.privacySensitive()` no texto, para que o iOS esconda o conteúdo quando o aparelho está bloqueado e o widget é exibido com redação. Como a informação é só categoria e tamanho, essa proteção é um cuidado extra, não uma necessidade.

## 2. Fórmula do índice e vetores de teste

A fórmula já existe no app, em `iosApp/Sources/SubGame/SubGameCore.swift` (`SubGameScoring.dailyIndex`):

- dias = dias de calendário entre 2026-01-01 e a data, no fuso America/Sao_Paulo (Brasília);
- índice = ((dias × 311) mod N + N) mod N, com N = tamanho do banco;
- o banco é ordenado por `id` antes do cálculo (`HangmanBank.load`, `sorted { $0.id < $1.id }`). Essa ordem entra no índice e precisa ser igual no widget.

Propriedade útil: 311 é primo e não divide 650 (N atual, o número de itens de `forca.json`). Logo, em cada ciclo de 650 dias, todas as palavras aparecem exatamente uma vez. Isso deixa de valer se N mudar (por exemplo, com um pacote de conteúdo com mais palavras) ou se N for múltiplo de 311.

Vetores de teste (N = 650, banco ordenado por `id`; calculados com Python a partir da mesma fórmula, ainda não conferidos contra o Swift):

| Data (Brasília) | Dias desde 2026-01-01 | Índice | Id esperado |
|---|---|---|---|
| 2026-01-01 | 0 | 0 | `abacaxi` |
| 2026-01-02 | 1 | 311 | `jundiai` |
| 2026-03-01 | 59 | 149 | `contador` |
| 2026-12-24 | 357 | 527 | `sanfona` |
| 2027-01-01 | 365 | 415 | `palmas` |

Esses vetores devem virar testes unitários no target `QuemSouEuTests` (já existente). Eles são a verificação principal do widget no CI, já que o widget não tem teste de interface.

## 3. Compartilhamento do índice diário

O widget é um processo separado. Ele não pode depender de memória do app, e o banco precisa ser igual ao que o app usa. Há um problema real: `HangmanBank.load(override:)` aceita um pacote de conteúdo (`ContentPack`) que substitui `forca.json`. Se o widget ler só o arquivo empacotado, ele pode mostrar uma palavra diferente da Forca do app quando houver um pacote instalado.

Recomendação: duas fontes, com prioridade clara.

1. Principal: o app escreve, no App Group, um arquivo `palavra-do-dia.json` com os próximos 14 dias já calculados. Ele usa o mesmo `HangmanBank.load(override:)` e o mesmo `dailyIndex` que a Forca usa. Campos por dia: data (`yyyy-MM-dd`, Brasília), `id`, `categoria`, `letras` (número de letras de `normalizada`; todas as 650 formas normalizadas são só letras, sem espaço nem hífen), `n` (tamanho do banco) e `versao` (1).
2. Reserva: se o arquivo não existir (o app nunca foi aberto depois da instalação do widget), ou se não houver entrada para o dia de hoje, o widget calcula com a fórmula da seção 2 sobre o `forca.json` empacotado no próprio widget. A reserva é o mesmo arquivo do app, incluído nos dois targets.

Para o app escrever o arquivo e pedir atualização do widget:
- escrever o arquivo sempre que o app abrir e o banco mudar (ou no primeiro uso do dia);
- chamar `WidgetCenter.shared.reloadAllTimelines()` logo após escrever o arquivo.

Recomendação de código, para não duplicar a fórmula: mover `dailyIndex` de `SubGameCore.swift` para `iosApp/Shared/IndiceDoDia.swift` e incluí-lo nos dois targets. Essa mudança é do app e fica para a fase 2 (seção 10).

Dados guardados no App Group são locais. Não há rede nem coleta, então a declaração de privacidade não muda (ver `docs/roadmap-2.4.0/PRIVACIDADE.md`, seção 5).

## 4. Target novo no XcodeGen (esboço, não aplicado)

Trecho para o `iosApp/project.yml` do owner. Não foi escrito no arquivo. Atenção: o `project.yml` já tem uma alteração não commitada (`MARKETING_VERSION` "2.4.0"); não sobrescreva essa mudança ao aplicar o trecho.

```yaml
  QuemSouEuWidget:
    type: app-extension
    platform: iOS
    sources:
      - path: Widget
      - path: Shared/IndiceDoDia.swift
      - path: Resources/SubGames/forca.json
        buildPhase: resources
    info:
      path: Widget/Info.plist
      properties:
        CFBundleDisplayName: Palavra do dia
        NSExtension:
          NSExtensionPointIdentifier: com.apple.widgetkit-extension
    entitlements:
      path: Widget/QuemSouEuWidget.entitlements
      properties:
        com.apple.security.application-groups:
          - group.br.com.quemsoueu.adivinha
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: br.com.quemsoueu.adivinha.widget
        PRODUCT_NAME: QuemSouEuWidget
        GENERATE_INFOPLIST_FILE: NO
        SKIP_INSTALL: YES
        CURRENT_PROJECT_VERSION: 45        # igual ao do app, sempre
        MARKETING_VERSION: "2.4.0"         # igual ao do app, sempre
        TARGETED_DEVICE_FAMILY: "1"
        IPHONEOS_DEPLOYMENT_TARGET: "17.0"
```

No target do app (`QuemSouEu`), adicionar a dependência de embutir o widget e o entitlement do App Group:

```yaml
    dependencies:
      - target: QuemSouEuWidget
        embed: true
    entitlements:
      path: QuemSouEu.entitlements
      properties:
        com.apple.security.application-groups:
          - group.br.com.quemsoueu.adivinha
```

`CURRENT_PROJECT_VERSION` e `MARKETING_VERSION` precisam ser iguais nos dois targets. Se não forem, o App Store Connect rejeita o build.

## 5. App Group e Apple Developer

Passos (feitos pelo owner no portal, não pelo repositório):

1. Criar o App ID `br.com.quemsoueu.adivinha.widget`, com a capability App Groups.
2. Criar o App Group `group.br.com.quemsoueu.adivinha`.
3. Ativar o mesmo App Group no App ID do app (`br.com.quemsoueu.adivinha`), se ainda não estiver ativo.
4. Criar um perfil de provisionamento de App Store para o widget, com o certificado de distribuição já usado pelo projeto.
5. Guardar o perfil como um segredo novo no GitHub, separado do atual (`APPLE_PROVISIONING_PROFILE`). O widget não reaproveita o perfil do app.

Arquivos de entitlements (novos, criados na fase 2):
- `iosApp/QuemSouEu.entitlements`, com o App Group acima.
- `iosApp/Widget/QuemSouEuWidget.entitlements`, com o mesmo App Group.

Hoje não existe nenhum arquivo `.entitlements` no repositório. Esse é o primeiro dos novos.

## 6. CI (`.github/workflows/`)

Pontos que mudam por causa do widget:

- `ExportOptions.plist`: o dicionário `provisioningProfiles` tem só `br.com.quemsoueu.adivinha`. Adicione `br.com.quemsoueu.adivinha.widget` com o nome do perfil novo.
- `ios-release.yml`: a etapa que lê os segredos (a lista com `APPLE_PROVISIONING_PROFILE`) precisa checar também o segredo do perfil do widget. Depois, a etapa que grava o perfil no disco precisa gravar os dois.
- `ios.yml` (build e testes): o `xcodegen generate` já roda; o build do scheme do app passa a incluir o widget. Confirme que o scheme do app builda o target `QuemSouEuWidget` como dependência de embutir.
- `ios-release.yml`: confirme que o envio ao TestFlight continua ativo (input `upload_to_testflight`, que precisa ser `true` para enviar).
- Tamanho do IPA: o CI tem uma checagem de tamanho desde a 2.3.0. O widget soma o `forca.json` (cerca de 235 KB) e o código, então confira o limite antes do primeiro envio.

## 7. Timeline (como o widget atualiza)

- Uma entrada por dia de Brasília, para hoje e os próximos 6 dias (7 entradas). A cada entrada, a data é o início do dia em Brasília (meia-noite no fuso America/Sao_Paulo), e a palavra é a do índice daquele dia.
- Política: `.after(fim)`, onde `fim` é a meia-noite de Brasília depois da última entrada. Assim o WidgetKit pede uma timeline nova a cada 7 dias, sem depender de atualização frequente.
- Sem rede. A timeline é calculada a partir do arquivo do App Group ou da reserva da seção 3.
- Quando o app escreve um arquivo novo, chama `reloadAllTimelines()`. O WidgetKit limita quantas atualizações por dia um widget pode ter, então não chame a cada abertura do app: só quando o arquivo mudar de fato.
- Teste: trocar a data do Simulador para 23:59 e 00:01 de Brasília e confirmar que o widget troca de palavra no horário certo, inclusive com o aparelho em outro fuso.

## 8. Deep link (`widgetURL`)

- O widget abre `quemsoueu://palavra-do-dia` ao ser tocado.
- O app hoje não tem esquema de URL (`Info.plist` sem `CFBundleURLTypes`) e não trata `onOpenURL`. Isso é uma mudança no app, na fase 2, fora deste plano.
- Enquanto isso não existir, o toque só abre o app, na tela inicial. Isso já é aceitável para a versão 1.

## 9. Riscos, incluindo o CI sem compilador local

- Esta máquina é Linux e não tem Xcode. Não é possível compilar Swift, WidgetKit nem o XcodeGen para o target do widget aqui. A validação fica no CI em macOS (`ios.yml`) e no Xcode, em um Mac, com Previews. Nenhuma das duas coisas foi feita nesta etapa.
- Se o CI do GitHub estiver bloqueado (por exemplo, por cobrança), não há como validar o widget. Não envie para o TestFlight sem o build verde.
- Divergência de índice: mitigada pelos vetores da seção 2, pelo arquivo do App Group e pela ordenação por `id`. Teste também com um pacote de conteúdo instalado.
- Número de versão diferente entre app e widget: a App Store rejeita. Mitigado por `CURRENT_PROJECT_VERSION` e `MARKETING_VERSION` iguais, nos dois targets.
- Perfil de provisionamento faltando: o build de App Store falha no CI. Mitigado pelo passo 5 da seção 5, antes de qualquer merge.
- Spoiler na tela bloqueada: mitigado por mostrar só categoria e tamanho (seção 1).
- Limite de atualizações do WidgetKit: mitigado pela timeline de 7 dias (seção 7).
- Declaração de privacidade: continua "Data Not Collected", porque o widget lê só o App Group local (seção 3).
- Acessibilidade: o widget precisa de rótulo de VoiceOver (`accessibilityLabel` com categoria e número de letras) e não depender de cor nas famílias `accessory*`.

## 10. Fases

| Fase | Entrega | Verificação |
|---|---|---|
| 0. Decisões | Versão de destino (2.4.0 ou posterior); quem faz o portal Apple; nome da URL do deep link | Aprovação do owner |
| 1. Apple Developer | App ID, App Group, perfil do widget, segredo no GitHub | Perfil baixado e válido |
| 2. Código | `Shared/IndiceDoDia.swift`, `Widget/` (timeline, views, `Info.plist`, entitlements), escrita do arquivo no App Group pelo app, `reloadAllTimelines()`, `onOpenURL` | `xcodegen generate` sem erro no CI |
| 3. Testes | Testes unitários com os vetores da seção 2; teste com pacote de conteúdo | CI verde em `ios.yml` |
| 4. CI de release | `ExportOptions.plist`, `ios-release.yml` com segundo perfil, checagem de tamanho | `ios-release.yml` com o widget no IPA |
| 5. TestFlight | Build com o widget em iPhone real: tela inicial (small e medium), tela bloqueada, virada do dia às 00:00 de Brasília | QA manual, com resultado anotado |
| 6. Publicação | Atualizar `LOJA.md` e os textos de novidades se o widget entrar na versão | Revisão do texto |

## 11. Esboço do código Swift da timeline (texto, não adicionado ao projeto)

Este bloco é só documentação. Não há arquivo `.swift` novo no projeto. Os nomes de `HangmanBank` e `dailyIndex` seguem o app; a leitura do App Group está resumida em comentário.

```swift
import SwiftUI
import WidgetKit

// Fórmula compartilhada com o app (SubGameScoring.dailyIndex).
enum IndiceDoDia {
    static let fuso = TimeZone(identifier: "America/Sao_Paulo") ?? .current

    static func calendario() -> Calendar {
        var calendario = Calendar(identifier: .gregorian)
        calendario.timeZone = fuso
        return calendario
    }

    static func inicioDoDia(_ data: Date) -> Date {
        calendario().startOfDay(for: data)
    }

    static func indice(count: Int, data: Date) -> Int {
        guard count > 0 else { return 0 }
        let cal = calendario()
        let origem = cal.date(from: DateComponents(year: 2026, month: 1, day: 1)) ?? data
        let dias = cal.dateComponents([.day], from: cal.startOfDay(for: origem), to: cal.startOfDay(for: data)).day ?? 0
        return ((dias * 311) % count + count) % count
    }
}

struct PalavraDoDiaEntry: TimelineEntry {
    let date: Date
    let categoria: String
    let letras: Int
}

struct PalavraDoDiaProvider: TimelineProvider {
    func placeholder(in context: Context) -> PalavraDoDiaEntry {
        PalavraDoDiaEntry(date: .now, categoria: "Forca Brasileira", letras: 7)
    }

    func getSnapshot(in context: Context, completion: @escaping (PalavraDoDiaEntry) -> Void) {
        completion(entrada(para: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PalavraDoDiaEntry>) -> Void) {
        let hoje = IndiceDoDia.inicioDoDia(.now)
        let cal = IndiceDoDia.calendario()
        // Uma entrada por dia de Brasília, para hoje e os próximos 6 dias.
        let entradas: [PalavraDoDiaEntry] = (0..<7).compactMap { deslocamento in
            guard let inicio = cal.date(byAdding: .day, value: deslocamento, to: hoje) else { return nil }
            return entrada(para: inicio)
        }
        let fim = cal.date(byAdding: .day, value: 7, to: hoje) ?? hoje.addingTimeInterval(7 * 86_400)
        completion(Timeline(entries: entradas, policy: .after(fim)))
    }

    private func entrada(para data: Date) -> PalavraDoDiaEntry {
        // 1. Ler palavra-do-dia.json do App Group (group.br.com.quemsoueu.adivinha)
        //    e procurar a entrada cuja data (yyyy-MM-dd, Brasília) é a do dia.
        // 2. Se não houver, carregar forca.json empacotado, ordenar por id
        //    e usar IndiceDoDia.indice(count:data:) para escolher a palavra.
        // Em ambos os casos, devolver categoria e número de letras, nunca a palavra.
        PalavraDoDiaEntry(date: data, categoria: "Animais", letras: 6) // substituir pela leitura real
    }
}

struct PalavraDoDiaView: View {
    let entry: PalavraDoDiaEntry
    @Environment(\.widgetFamily) private var familia

    var body: some View {
        switch familia {
        case .accessoryInline:
            Text("Palavra do dia · \(entry.categoria)")
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2) {
                Text("Palavra do dia").font(.caption2.bold())
                Text(entry.categoria).font(.headline).lineLimit(1)
                Text("\(entry.letras) letras").font(.caption)
            }
            .widgetAccentable()
            .privacySensitive()
        default:
            VStack(alignment: .leading, spacing: 4) {
                Text("Palavra do dia").font(.caption.bold())
                Text(entry.categoria).font(.headline).lineLimit(2)
                Text("\(entry.letras) letras").font(.subheadline)
                Spacer(minLength: 0)
                Text("Toque para jogar").font(.caption2)
            }
            .privacySensitive()
        }
    }
}

struct PalavraDoDiaWidget: Widget {
    let kind = "PalavraDoDia"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PalavraDoDiaProvider()) { entrada in
            PalavraDoDiaView(entry: entrada)
                .containerBackground(.fill.tertiary, for: .widget)
                .widgetURL(URL(string: "quemsoueu://palavra-do-dia"))
        }
        .configurationDisplayName("Palavra do dia")
        .description("A palavra da Forca Brasileira de hoje, com categoria e número de letras.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryInline, .accessoryRectangular])
    }
}
```

Observações sobre o esboço:
- `containerBackground` vale para os tamanhos de tela inicial. Nas famílias `accessory*` ele é ignorado. Confirme no Xcode, em um Mac.
- `entrada(para:)` é o ponto a implementar na fase 2. O esboço usa um valor fixo só para mostrar a forma do código.
- Não há uso de `WidgetCenter` no esboço. A chamada `reloadAllTimelines()` fica no app (seção 3).

## 12. Decisões para o owner

1. Versão de destino: 2.4.0 ou a seguinte (recomendação: a seguinte).
2. Quem configura o portal Apple (App ID, App Group, perfil).
3. Esquema de URL `quemsoueu://` ou Universal Link, se o toque deve abrir direto na Forca do dia.
4. Se o widget deve mostrar "Feito hoje" quando o desafio já foi concluído. Isso exige que o app escreva o estado do desafio no App Group, o que é uma fase extra.
