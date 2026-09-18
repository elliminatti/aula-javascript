# Diário do Bem-Estar

App iOS nativo (SwiftUI + SwiftData + Swift Charts) para registrar, em dois minutos por dia,
como você se sentiu — e descobrir o que realmente anda junto com o seu bem-estar.

- **Alvo:** iOS 26 (`IPHONEOS_DEPLOYMENT_TARGET = 26.0`), iPhone e iPad
- **Requisito:** Xcode 26 ou superior
- **Privacidade:** tudo fica no aparelho. Sem conta, sem servidor, sem rede.

## O que o app faz

| Pergunta | Como aparece |
| --- | --- |
| Como você está se sentindo? | Escala de 0 a 10, com emoji e rótulo |
| Você trabalhou? | Sim / Não (e pode ficar sem resposta) |
| Fez exercício? | Sim / Não |
| Falou com amigos ou familiares? | Sim / Não |
| Dormiu mais de 6 horas? | Sim / Não |
| Fez alguma prática espiritual? | Sim / Não |
| Está doente? | Sim / Não |
| Choveu? Fez frio ou calor? | Sim / Não + Frio / Ameno / Calor |
| Qual sentimento predominou? | 16 opções agrupadas por tom |
| **Três coisas pelas quais você é grato** | **Cartão de destaque, com sugestões que giram a cada dia** |

Mais: anotação livre, histórico editável (dá para preencher um dia passado),
mural de gratidão com busca e palavras que mais se repetem, exportação em JSON
e dados de exemplo para ver as estatísticas funcionando.

### Lembrete diário

Nos Ajustes (ou já na primeira abertura) você escolhe o horário. O app agenda
sete `UNCalendarNotificationTrigger` repetentes — um por dia da semana, só para
variar o texto. Quem acorda o app é o próprio iOS: funciona offline e sem servidor.

### Estatísticas

A aba de estatísticas cruza cada fator com a nota do dia:

- média dos dias **com** e **sem** o fator, com o número de dias de cada lado;
- **correlação ponto-bisserial** (Pearson com o fator codificado como 0/1);
- **valor-p bilateral** pelo teste t (`t = r·√((n−2)/(1−r²))`, via função beta incompleta regularizada);
- combinações de dois fatores (ex.: exercício + sono);
- média por dia da semana, sentimentos mais frequentes, série diária com média móvel de 7 dias.

Três decisões de honestidade embutidas no código:

1. Pergunta sem resposta é `nil`, não "não" — o dia é descartado **só** daquele cruzamento.
2. Um fator só sai de "dados insuficientes" com pelo menos 3 dias de cada lado
   (`StatsEngine.minimumGroupSize`), e nenhuma leitura em texto aparece antes de 7 dias registrados.
3. A tela diz, com todas as letras, que correlação não é causa.

## Como abrir

```bash
open DiarioBemEstar.xcodeproj
```

Selecione o target **DiarioBemEstar**, um simulador com iOS 26 e rode (⌘R).
Para rodar no seu iPhone, troque o `PRODUCT_BUNDLE_IDENTIFIER` (hoje
`com.exemplo.DiarioBemEstar`) e escolha seu time em *Signing & Capabilities*.

Se preferir gerar o projeto do zero em vez de usar o `.xcodeproj` versionado:

```bash
brew install xcodegen && xcodegen generate
```

## Estrutura

```
DiarioBemEstar/
├─ DiarioBemEstar.xcodeproj/      # projeto (grupos sincronizados com o sistema de arquivos)
├─ project.yml                    # alternativa via XcodeGen
├─ DiarioBemEstar/                # o app
│  ├─ DiarioBemEstarApp.swift
│  ├─ Model/DailyEntry.swift      # @Model do SwiftData
│  ├─ Notifications/              # permissão + lembrete diário
│  ├─ Views/                      # Hoje, Histórico, Gratidão, Estatísticas, Ajustes
│  ├─ Components/                 # MoodPicker, YesNoPicker, chips, cartões
│  ├─ Support/                    # cores, formatadores, chaves do AppStorage
│  └─ Assets.xcassets
└─ WellbeingCore/                 # pacote Swift com o domínio e a estatística
   ├─ Sources/WellbeingCore/      # compilado dentro do app (grupo sincronizado)
   └─ Tests/WellbeingCoreTests/   # testes XCTest
```

`WellbeingCore` é um pacote Swift de propósito: não importa SwiftUI nem SwiftData,
então a matemática pode ser testada isolada. O app compila esses arquivos direto
no seu target (não há `import WellbeingCore` nas telas).

## Testes

```bash
cd WellbeingCore && swift test
```

Cobrem: média e desvio padrão, Pearson e ponto-bisserial, beta incompleta,
valor-p contra valores clássicos da tabela t, separação de grupos por fator,
exclusão de perguntas não respondidas, sequência de dias, média móvel, temas
das gratidões e o gerador de dados de exemplo.

## Limites conhecidos

- O ícone do app é um `AppIcon.appiconset` vazio: para publicar, coloque um PNG 1024×1024.
- Sem sincronização entre aparelhos (seria um `ModelConfiguration` com CloudKit).
- O app não substitui acompanhamento profissional, e diz isso na tela de estatísticas.
