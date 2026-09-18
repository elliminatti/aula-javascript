import XCTest
@testable import WellbeingCore

final class StatisticsTests: XCTestCase {

    func testMeanAndStandardDeviation() {
        XCTAssertNil(Statistics.mean([]))
        XCTAssertEqual(Statistics.mean([2, 4, 6])!, 4, accuracy: 1e-12)
        XCTAssertNil(Statistics.standardDeviation([5]))
        // Desvio amostral de [2, 4, 4, 4, 5, 5, 7, 9] = 2.13808993...
        XCTAssertEqual(Statistics.standardDeviation([2, 4, 4, 4, 5, 5, 7, 9])!, 2.138089935, accuracy: 1e-8)
    }

    func testPearsonExtremes() {
        XCTAssertEqual(Statistics.pearson([1, 2, 3, 4], [2, 4, 6, 8])!, 1, accuracy: 1e-12)
        XCTAssertEqual(Statistics.pearson([1, 2, 3, 4], [8, 6, 4, 2])!, -1, accuracy: 1e-12)
        // Série constante: correlação indefinida, não zero.
        XCTAssertNil(Statistics.pearson([1, 1, 1, 1], [1, 2, 3, 4]))
        XCTAssertNil(Statistics.pearson([1, 2, 3], [1, 2]))
    }

    func testPointBiserialMatchesPearsonOnZeroOne() {
        let flags = [true, true, false, false, true, false]
        let moods: [Double] = [8, 9, 4, 5, 7, 6]
        let viaPoint = Statistics.pointBiserial(flags: flags, values: moods)!
        let viaPearson = Statistics.pearson(flags.map { $0 ? 1.0 : 0.0 }, moods)!
        XCTAssertEqual(viaPoint, viaPearson, accuracy: 1e-12)
        XCTAssertGreaterThan(viaPoint, 0.7)
    }

    func testCohensD() {
        let d = Statistics.cohensD([8, 9, 7, 8], [5, 4, 6, 5])!
        XCTAssertGreaterThan(d, 2)
    }

    /// Valores conferidos contra a definição analítica da beta incompleta.
    func testRegularizedIncompleteBeta() {
        XCTAssertEqual(Statistics.regularizedIncompleteBeta(x: 0.5, a: 2, b: 2), 0.5, accuracy: 1e-12)
        XCTAssertEqual(Statistics.regularizedIncompleteBeta(x: 0.2, a: 1, b: 1), 0.2, accuracy: 1e-12)
        XCTAssertEqual(Statistics.regularizedIncompleteBeta(x: 0.5, a: 5, b: 2), 0.109375, accuracy: 1e-10)
        // I_x(0.5, 0.5) = (2/π)·asin(√x)
        let expected = 2 / Double.pi * asin(0.3.squareRoot())
        XCTAssertEqual(Statistics.regularizedIncompleteBeta(x: 0.3, a: 0.5, b: 0.5), expected, accuracy: 1e-10)
        XCTAssertEqual(Statistics.regularizedIncompleteBeta(x: 0, a: 2, b: 3), 0)
        XCTAssertEqual(Statistics.regularizedIncompleteBeta(x: 1, a: 2, b: 3), 1)
    }

    /// Cada par abaixo é um valor crítico clássico da tabela t bilateral.
    func testTwoSidedPValueMatchesStudentTTable() {
        let cases: [(df: Int, t: Double, p: Double)] = [
            (10, 2.228, 0.05),
            (5, 2.571, 0.05),
            (20, 2.086, 0.05),
            (30, 3.646, 0.001)
        ]
        for testCase in cases {
            let tSquared = testCase.t * testCase.t
            let r = (tSquared / (tSquared + Double(testCase.df))).squareRoot()
            let p = Statistics.twoSidedPValue(correlation: r, count: testCase.df + 2)!
            XCTAssertEqual(p, testCase.p, accuracy: 0.0005, "df=\(testCase.df)")
        }
    }

    func testPValueEdgeCases() {
        XCTAssertNil(Statistics.twoSidedPValue(correlation: 0.9, count: 2))
        XCTAssertEqual(Statistics.twoSidedPValue(correlation: 0, count: 30)!, 1, accuracy: 1e-9)
        XCTAssertEqual(Statistics.twoSidedPValue(correlation: 1, count: 30)!, 0, accuracy: 1e-9)
        // O sinal da correlação não altera o valor-p bilateral.
        let positive = Statistics.twoSidedPValue(correlation: 0.6, count: 20)!
        let negative = Statistics.twoSidedPValue(correlation: -0.6, count: 20)!
        XCTAssertEqual(positive, negative, accuracy: 1e-12)
        XCTAssertLessThan(positive, 0.01)
    }
}
