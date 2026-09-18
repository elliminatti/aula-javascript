import Foundation

/// Funções estatísticas usadas pelo motor de análise.
///
/// Tudo aqui é determinístico e sem estado, para poder ser testado sozinho.
public enum Statistics {

    public static func mean(_ values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +) / Double(values.count)
    }

    /// Desvio padrão amostral (n - 1). Retorna `nil` com menos de 2 valores.
    public static func standardDeviation(_ values: [Double]) -> Double? {
        guard values.count > 1, let m = mean(values) else { return nil }
        let sum = values.reduce(0) { $0 + ($1 - m) * ($1 - m) }
        return (sum / Double(values.count - 1)).squareRoot()
    }

    /// Correlação de Pearson. Retorna `nil` se faltarem pares ou se alguma das
    /// séries for constante (correlação indefinida).
    public static func pearson(_ xs: [Double], _ ys: [Double]) -> Double? {
        guard xs.count == ys.count, xs.count > 1,
              let mx = mean(xs), let my = mean(ys) else { return nil }

        var sxy = 0.0, sxx = 0.0, syy = 0.0
        for index in xs.indices {
            let dx = xs[index] - mx
            let dy = ys[index] - my
            sxy += dx * dy
            sxx += dx * dx
            syy += dy * dy
        }
        let denominator = (sxx * syy).squareRoot()
        guard denominator > 0 else { return nil }
        return min(max(sxy / denominator, -1), 1)
    }

    /// Correlação ponto-bisserial: um fator sim/não contra uma nota numérica.
    /// É matematicamente a Pearson com o fator codificado como 0 e 1.
    public static func pointBiserial(flags: [Bool], values: [Double]) -> Double? {
        guard flags.count == values.count else { return nil }
        return pearson(flags.map { $0 ? 1.0 : 0.0 }, values)
    }

    /// Cohen's d — tamanho do efeito entre os dois grupos (com e sem o fator).
    public static func cohensD(_ groupA: [Double], _ groupB: [Double]) -> Double? {
        guard groupA.count > 1, groupB.count > 1,
              let ma = mean(groupA), let mb = mean(groupB),
              let sa = standardDeviation(groupA), let sb = standardDeviation(groupB) else { return nil }
        let na = Double(groupA.count), nb = Double(groupB.count)
        let pooledVariance = ((na - 1) * sa * sa + (nb - 1) * sb * sb) / (na + nb - 2)
        guard pooledVariance > 0 else { return nil }
        return (ma - mb) / pooledVariance.squareRoot()
    }

    /// Valor-p bilateral para uma correlação `r` observada em `n` pares,
    /// sob a hipótese nula de correlação zero.
    ///
    /// Usa `t = r * sqrt((n - 2) / (1 - r²))` com n - 2 graus de liberdade e
    /// a identidade `P(|T| > t) = I_x(df/2, 1/2)`, com `x = df / (df + t²)`.
    public static func twoSidedPValue(correlation r: Double, count n: Int) -> Double? {
        guard n > 2 else { return nil }
        let df = Double(n - 2)
        let r2 = min(r * r, 1)
        if r2 >= 1 { return 0 }
        let t2 = r2 * df / (1 - r2)
        let x = df / (df + t2)
        return regularizedIncompleteBeta(x: x, a: df / 2, b: 0.5)
    }

    // MARK: - Função beta incompleta

    /// Beta incompleta regularizada `I_x(a, b)`, por fração contínua
    /// (algoritmo clássico de Lentz, como no Numerical Recipes).
    public static func regularizedIncompleteBeta(x: Double, a: Double, b: Double) -> Double {
        guard a > 0, b > 0 else { return .nan }
        if x <= 0 { return 0 }
        if x >= 1 { return 1 }

        let logPrefix = lgamma(a + b) - lgamma(a) - lgamma(b)
            + a * Foundation.log(x) + b * Foundation.log1p(-x)
        let front = Foundation.exp(logPrefix)

        // A fração contínua converge rápido só de um lado; do outro usamos a
        // simetria I_x(a, b) = 1 - I_(1-x)(b, a).
        if x < (a + 1) / (a + b + 2) {
            return front * betaContinuedFraction(x: x, a: a, b: b) / a
        } else {
            let mirrored = Foundation.exp(
                lgamma(a + b) - lgamma(a) - lgamma(b)
                    + b * Foundation.log1p(-x) + a * Foundation.log(x)
            )
            return 1 - mirrored * betaContinuedFraction(x: 1 - x, a: b, b: a) / b
        }
    }

    private static func betaContinuedFraction(x: Double, a: Double, b: Double) -> Double {
        let tiny = 1e-30
        let epsilon = 3e-12
        let maxIterations = 300

        let qab = a + b
        let qap = a + 1
        let qam = a - 1

        var c = 1.0
        var d = 1 - qab * x / qap
        if abs(d) < tiny { d = tiny }
        d = 1 / d
        var result = d

        for m in 1...maxIterations {
            let mDouble = Double(m)
            let m2 = 2 * mDouble

            // Passo par.
            var numerator = mDouble * (b - mDouble) * x / ((qam + m2) * (a + m2))
            d = 1 + numerator * d
            if abs(d) < tiny { d = tiny }
            c = 1 + numerator / c
            if abs(c) < tiny { c = tiny }
            d = 1 / d
            result *= d * c

            // Passo ímpar.
            numerator = -(a + mDouble) * (qab + mDouble) * x / ((a + m2) * (qap + m2))
            d = 1 + numerator * d
            if abs(d) < tiny { d = tiny }
            c = 1 + numerator / c
            if abs(c) < tiny { c = tiny }
            d = 1 / d
            let delta = d * c
            result *= delta

            if abs(delta - 1) < epsilon { break }
        }
        return result
    }
}
