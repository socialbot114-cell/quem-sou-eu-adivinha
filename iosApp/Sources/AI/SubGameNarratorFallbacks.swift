import Foundation

/// Frases de reserva do narrador, por tom e evento. Não citam jogo nem rodada, então valem para qualquer sub-jogo.
/// A escolha é determinística: a mesma semente sempre devolve a mesma frase.
enum SubGameNarratorFallbacks {
    /// Todas as frases de reserva para o evento no tom dado (pelo menos quatro por combinação).
    static func phrases(for event: SubGameNarrator.Event, tone: NarratorTone) -> [String] {
        switch tone {
        case .calm:
            switch event {
            case .start:
                return ["Respira e vamos lá, sem pressa.", "Partida começando. Com calma, você chega lá.", "Vamos juntos, no seu ritmo.", "Tudo pronto para começar. Boa sorte!"]
            case .correct:
                return ["Isso mesmo, boa leitura das pistas.", "Acertou. Seguimos com calma.", "Muito bem, essa veio certinha.", "Boa! Continue no seu ritmo."]
            case .wrong:
                return ["Tudo bem, errar faz parte. Tente de novo.", "Não foi dessa vez. Respira e olha as pistas.", "Sem pressa, dá para virar esse jogo.", "Erro sem drama. Próxima rodada."]
            case .win:
                return ["Partida concluída. Muito bem jogado.", "Você chegou ao fim com calma e bons resultados.", "Vitória tranquila. Parabéns!", "Fim de partida, e você foi bem."]
            case .lose:
                return ["Desta vez não deu. Descanse e tente outra vez.", "Fim da partida. Cada rodada ensina algo.", "Não foi o seu dia, mas a próxima vem.", "Partida encerrada. Respire e recomece quando quiser."]
            }
        case .playful:
            switch event {
            case .start:
                return ["Bora! Vamos ver quem manda aqui.", "Valendo! Hora de mostrar o que sabe.", "Partida no ar. Não me decepcione!", "Aquece os neurônios que a diversão começou."]
            case .correct:
                return ["Acertou! Até parece fácil, né?", "Boa! O cérebro tá em forma hoje.", "Mandou bem, craque da adivinhação.", "Acertou de primeira? Que exibido, hein!"]
            case .wrong:
                return ["Ops! Essa escapou por pouco.", "Errou, mas a gente perdoa. Bora de novo!", "Eita, essa passou batido. Tenta outra!", "Quase lá... ou nem tanto, hehe."]
            case .win:
                return ["Vitória! Você zerou a partida com estilo.", "Ganhou! Agora ninguém segura você.", "Fim de jogo e você saiu por cima!", "Campeão da partida. Convencido já?"]
            case .lose:
                return ["Perdeu essa, mas o desafio continua!", "Derrota com graça. Revanche já?", "Fim de jogo. Bora de novo que a sorte muda!", "Essa foi para o livro dos micos. Revanche?"]
            }
        case .serious:
            switch event {
            case .start:
                return ["Partida iniciada. Atenção às pistas.", "Começamos. Leia cada pista com cuidado.", "Rodadas iniciadas. Concentre-se nas informações.", "Início da partida. Avalie com cuidado."]
            case .correct:
                return ["Resposta correta. Análise precisa.", "Acerto confirmado. Siga com o mesmo critério.", "Correto. Bom raciocínio.", "Resposta validada. Boa leitura."]
            case .wrong:
                return ["Resposta incorreta. Reavalie as pistas.", "Erro registrado. Concentre-se na próxima.", "Não confere. Analise com mais atenção.", "Resposta errada. Use as pistas disponíveis."]
            case .win:
                return ["Partida encerrada com vitória.", "Resultado final favorável. Bom desempenho.", "Vitória confirmada. Desempenho consistente.", "Fim da partida. Aproveitamento satisfatório."]
            case .lose:
                return ["Partida encerrada sem vitória.", "Resultado final desfavorável. Revise as pistas.", "Derrota registrada. Reveja os erros e siga.", "Fim da partida. Analise os erros para a próxima."]
            }
        }
    }

    /// Uma frase de reserva, escolhida pela semente (um número qualquer, como o número da rodada).
    /// Semente negativa também funciona: o índice fica sempre dentro da lista.
    static func phrase(for event: SubGameNarrator.Event, tone: NarratorTone, seed: Int) -> String {
        let options = phrases(for: event, tone: tone)
        let count = options.count
        guard count > 0 else {
            return ""
        }
        let index = ((seed % count) + count) % count
        return options[index]
    }
}
