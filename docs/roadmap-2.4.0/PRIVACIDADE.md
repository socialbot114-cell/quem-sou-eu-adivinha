# Política de privacidade: publicação e migração (2.4.0)

Data: 2026-12-24.
Página entregue: `site/privacidade/index.html` (PT-BR, responsiva, sem recursos externos, sem cookies, sem medição).

> **Decisão do dono:** comprar um domínio próprio (por exemplo, no registro.br) é uma escolha sua e tem custo anual. Esta página funciona sem domínio, com uma URL do GitHub Pages ou do Cloudflare Pages. Nada aqui foi comprado, configurado ou enviado a algum serviço.

## 1. Antes de publicar

- Troque `[EMAIL_DE_CONTATO]` (aparece quatro vezes em `site/privacidade/index.html`: duas nos links `mailto:` e duas no texto) por um endereço genérico de contato que você controle. Não use e-mail pessoal. A página não pode ir ao ar com o placeholder, porque a App Review e os usuários precisam de um contato.
- A data "24 de dezembro de 2026" precisa ser atualizada se o texto mudar.
- Confira que o texto continua fiel ao app (seção 2). Se algum recurso mudar, atualize a página antes de enviar a versão.

## 2. O que a política afirma e onde foi conferido no código

| Afirmação da página | Evidência no código (branch `release/2.4.0`) |
|---|---|
| Não há servidor nem envio de dados ao desenvolvedor | Nenhum `URLSession`, `URLRequest` ou `dataTask` em `iosApp/Sources` |
| Não coleta dados pessoais; declaração de privacidade "Data Not Collected" | `iosApp/Resources/PrivacyInfo.xcprivacy`: `NSPrivacyTracking` false e `NSPrivacyCollectedDataTypes` vazio |
| Sem permissão de câmera, fotos, microfone ou localização | `iosApp/Info.plist` sem chaves `NS*UsageDescription` |
| Dados só no aparelho (progresso, preferências, relatos) | `UserDefaults` e arquivos locais em `iosApp/Sources/Persistence` e `Product/AnswerReportStore.swift` |
| Até 500 relatos | `AnswerReportStore.limit = 500` |
| Ranking local das melhores pontuações, só no aparelho | `iosApp/Sources/Product/RankingStore.swift` (UserDefaults, sem rede, sem Game Center). Arquivo não commitado no momento desta revisão: se não entrar na 2.4.0, remova essa linha da seção 3 da página |
| Relatos só saem por exportação do usuário | `Settings/SettingsView.swift`: `ShareLink` em "Exportar relatos"; texto "Os relatos ficam neste aparelho e só saem daqui se você exportar." |
| IA no aparelho, com Apple Intelligence; sem IA, frases prontas | `iosApp/Sources/AI/GameAIEngine.swift` (`FoundationModels`, `SystemLanguageModel`) e `GameAI.swift` (`#if canImport`) |
| Lembrete local e opcional; permissão só quando ligado | `iosApp/Sources/Settings/DailyReminder.swift` (`UNCalendarNotificationTrigger`, sem push) |
| Compra "Pagar um café" processada pela App Store | `iosApp/Sources/Support/SupportCard.swift` (StoreKit, produto consumível) |
| Links externos abrem no navegador | `iosApp/Sources/Geo/GeoPhotoCreditsView.swift` (`Link`) |
| Avaliação pela App Store e compartilhar o jogo; contadores locais | `iosApp/Sources/Product/ReviewPrompter.swift` (`SKStoreReviewController`, contadores em UserDefaults); `SettingsView.swift` (`AppStoreLinks`) |
| Sem conta, sem login | Nenhuma tela de autenticação em `iosApp/Sources/Views` |

Se qualquer linha deixar de ser verdade numa versão futura (por exemplo, se entrar um SDK de análise, um login ou um servidor de conteúdo), a página e a declaração de privacidade na App Store Connect precisam mudar juntas, antes de enviar a versão.

## 3. Migração para domínio próprio

### 3.1 Opções de hospedagem

| Opção | Custo | Quando usar |
|---|---|---|
| GitHub Pages com URL padrão (`usuario.github.io/repositorio/privacidade/`) | Zero | Publicar já, sem depender de compra |
| GitHub Pages com domínio próprio (CNAME) | Custo anual do domínio (decisão do dono) | Quando quiser URL própria e estável |
| Cloudflare Pages com domínio próprio | Custo anual do domínio (decisão do dono) | Quando quiser HTTPS automático e DNS gerenciado no Cloudflare |

A URL sugerida para o domínio próprio é `https://<dominio>/privacidade/`, com a barra final. Um servidor estático costuma redirecionar `/privacidade` para `/privacidade/`, e a barra final evita o redirecionamento. Exemplo de formato: `https://quemsoueu.com.br/privacidade/`. O nome de exemplo não foi verificado quanto à disponibilidade.

### 3.2 Passo a passo com GitHub Pages

1. Escolha o domínio e registre-o no registro.br (domínio `.com.br` é o caminho usual para o público brasileiro). O cadastro pede os dados do titular, que ficam com você.
2. GitHub Pages publica apenas da raiz de um repositório ou da pasta `/docs`. A pasta `site/` deste repositório não pode ser publicada diretamente. Copie o conteúdo de `site/` para a raiz do repositório de site (o repositório que já hospeda o site atual), para que a página fique em `/privacidade/`.
3. No repositório do site, crie um arquivo `CNAME` na raiz com o domínio, uma linha, sem `https://`. Esse arquivo é criado por você, na hora da publicação; não está neste repositório.
4. No DNS do domínio:
   - para o domínio raiz (apex), registros `A` apontando para os IPs de GitHub Pages;
   - para `www`, um registro `CNAME` apontando para `<usuario>.github.io`.
   Os IPs e os nomes exatos estão na documentação oficial do GitHub Pages, sobre domínio personalizado. Confira lá antes de configurar.
5. Em Settings > Pages, informe o domínio personalizado e aguarde a verificação de DNS.
6. Quando o certificado HTTPS for emitido, marque "Enforce HTTPS".

### 3.3 Passo a passo com Cloudflare Pages

1. Registre o domínio no registro.br e troque os servidores DNS para os do Cloudflare (ou transfira a zona para o Cloudflare, conforme a conta).
2. No Cloudflare Pages, conecte o repositório. Diretório de saída: `site` (se o repositório contiver `site/` sem alterações) ou a raiz, conforme a estrutura escolhida.
3. Em Custom domains, adicione o domínio. O Cloudflare cria o registro DNS e o certificado HTTPS.

### 3.4 Verificação antes de trocar a URL no App Store Connect

- `https://<dominio>/privacidade/` responde 200, com cadeado HTTPS, sem aviso de conteúdo misto.
- A página abre no Safari do iPhone, no modo claro e no escuro, com o texto legível.
- Não existe mais `[EMAIL_DE_CONTATO]` na página publicada.
- A URL antiga (`https://socialbot114-cell.github.io/quem-sou-eu-adivinha-site/privacy.html`) continua no ar, ou redireciona, até a troca estar confirmada.

## 4. Atualizar a URL no App Store Connect

1. Abra App Store Connect > Meus Apps > Quem Sou Eu? Adivinha (id 6810873964).
2. Em App Information (informações do app, no nível do app, não da versão), no campo Privacy Policy URL, cole a URL nova e salve.
3. Confira os campos Support URL e Marketing URL. Eles apontam para o site atual; troque-os só se quiser que o domínio novo apareça também neles.
4. Confira no App Store Connect se a mudança pede nova submissão. Em geral, a URL é metadado e não exige novo build, mas verifique na própria tela antes de supor.
5. Depois de salvar, abra a URL nova a partir do link da App Store Connect para confirmar que ela resolve.
6. Atualize os documentos internos: `docs/APP_STORE_SUBMISSION.md` (seção URLs), `docs/roadmap-2.4.0/LOJA.md` (seção 1) e `store-kit/RELEASE_2.4.0.md` (seção d).

Nada disso é automático. Quem faz a compra, a configuração do DNS e a troca na App Store Connect é o dono da conta.

## 5. Quando revisar esta política

- Ao mudar qualquer linha da seção 2.
- Ao lançar o widget "Palavra do dia" (`docs/roadmap-2.4.0/WIDGET.md`). O plano lê apenas dados locais, por App Group, no próprio aparelho, então a política continua válida. Mesmo assim, confirme a seção 3 e atualize a data.
- Ao entrar qualquer SDK de terceiros, análise, login ou compra de outro tipo.
