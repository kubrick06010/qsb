import Foundation
import Testing
@testable import QSBCore

@Test(arguments: ForecastingMethod.allCases)
func portableForecastingAcceptsValidRequest(method: ForecastingMethod) {
    let diagnostics = ForecastingValidator.diagnostics(for: validRequest(for: method))
    #expect(diagnostics.isEmpty)
}

@Test(arguments: ForecastingMethod.allCases)
func portableForecastingRequestJSONRoundTrips(method: ForecastingMethod) throws {
    let request = validRequest(for: method)
    let encoded = try ForecastingModelJSON.encodeRequest(request)
    #expect(try ForecastingModelJSON.decodeRequest(from: encoded) == request)
}

@Test(arguments: ForecastingMethod.allCases)
func portableForecastingSolutionDocumentJSONRoundTrips(method: ForecastingMethod) throws {
    let backend = NativeEducationalForecastingBackend()
    let request = validRequest(for: method)
    let solution = try backend.solve(request)
    #expect(solution.method == method)

    let document = backend.solutionDocument(for: request, solution: solution)
    let encoded = try ForecastingModelJSON.encodeSolutionDocument(document)
    #expect(try ForecastingModelJSON.decodeSolutionDocument(from: encoded) == document)
}

@Test func portableForecastingValidatorReportsCollinearPredictors() {
    let request = regressionRequest(rows: (1...4).map { [Double($0), 2 * Double($0)] })
    expectOnlyError("forecasting.regression.rankDeficient", at: "model.model.observations", for: request)
}

@Test func portableForecastingValidatorReportsPredictorCollinearWithIntercept() {
    let request = regressionRequest(rows: (1...4).map { [Double($0), 5] })
    expectOnlyError("forecasting.regression.rankDeficient", at: "model.model.observations", for: request)
}

@Test func portableForecastingValidatorReportsInsufficientRegressionObservations() {
    let request = regressionRequest(rows: [[1, 3], [2, 1]])
    expectOnlyError("forecasting.regression.observations.insufficient", at: "model.model.observations", for: request)
}

@Test(arguments: [0, -1])
func portableForecastingValidatorRejectsNonpositiveHorizon(periodsAhead: Int) {
    let request = ForecastingRequest(model: seasonalSeries, method: .linearTrend, periodsAhead: periodsAhead)
    expectOnlyError("forecasting.periodsAhead.nonpositive", at: "periodsAhead", for: request)
}

// The series has eight observations, so a window of eight leaves none to forecast.
@Test(arguments: [nil, 0, 8])
func portableForecastingValidatorRejectsInvalidWindow(windowSize: Int?) {
    let request = ForecastingRequest(model: seasonalSeries, method: .movingAverage, windowSize: windowSize)
    expectOnlyError("forecasting.movingAverage.window.invalid", at: "windowSize", for: request)
}

@Test(arguments: [nil, 0, 1.5, .nan])
func portableForecastingValidatorRejectsInvalidAlpha(alpha: Double?) {
    let request = ForecastingRequest(model: seasonalSeries, method: .exponentialSmoothing, alpha: alpha)
    expectOnlyError("forecasting.exponentialSmoothing.alpha.invalid", at: "alpha", for: request)
}

// Eight observations hold only one complete season of length five.
@Test(arguments: [nil, 1, 5])
func portableForecastingValidatorRejectsInvalidSeasonLength(seasonLength: Int?) {
    let request = ForecastingRequest(model: seasonalSeries, method: .multiplicativeSeasonalDecomposition, seasonLength: seasonLength)
    expectOnlyError("forecasting.seasonal.seasonLength.invalid", at: "seasonLength", for: request)
}

@Test func portableForecastingValidatorRejectsMethodModelMismatch() {
    let regressionOnSeries = ForecastingRequest(model: seasonalSeries, method: .ordinaryLeastSquares)
    let trendOnRegression = ForecastingRequest(model: validRequest(for: .ordinaryLeastSquares).model, method: .linearTrend)
    expectOnlyError("forecasting.method.modelMismatch", at: "method", for: regressionOnSeries)
    expectOnlyError("forecasting.method.modelMismatch", at: "method", for: trendOnRegression)
}

@Test func portableValidateOnlyForecastingBackendReportsButDoesNotSolve() {
    let backend = ValidateOnlyForecastingBackend()
    let valid = validRequest(for: .movingAverage)
    let invalid = ForecastingRequest(model: seasonalSeries, method: .movingAverage, windowSize: 8)

    #expect(backend.validationReport(for: valid).isValid)
    let report = backend.validationReport(for: invalid)
    #expect(!report.isValid)
    #expect(report.backend == .validateOnly)
    #expect(report.diagnostics.map(\.code) == ["forecasting.movingAverage.window.invalid"])
    #expect(throws: ForecastingModelError.self) { try backend.solve(valid) }
}

private let seasonalSeries = ForecastingModelEnvelope.timeSeries(
    TimeSeriesModel(
        title: "Portable demand",
        timeUnit: "Quarter",
        valueName: "Demand",
        observations: [10, 14, 12, 18, 13, 17, 15, 22].enumerated().map { index, value in
            TimeSeriesObservation(label: "Q\(index + 1)", value: value)
        }
    )
)

private func validRequest(for method: ForecastingMethod) -> ForecastingRequest {
    switch method {
    case .linearTrend:
        ForecastingRequest(model: seasonalSeries, method: method, periodsAhead: 2)
    case .movingAverage:
        ForecastingRequest(model: seasonalSeries, method: method, periodsAhead: 2, windowSize: 3)
    case .exponentialSmoothing:
        ForecastingRequest(model: seasonalSeries, method: method, periodsAhead: 2, alpha: 0.3)
    case .multiplicativeSeasonalDecomposition:
        ForecastingRequest(model: seasonalSeries, method: method, periodsAhead: 2, seasonLength: 4)
    case .ordinaryLeastSquares:
        regressionRequest(rows: [[1, 3], [2, 1], [3, 4], [4, 2], [5, 6]])
    }
}

private func regressionRequest(rows: [[Double]]) -> ForecastingRequest {
    let model = RegressionModel(
        title: "Portable regression",
        dependentVariable: "y",
        independentVariables: ["x1", "x2"],
        observations: rows.enumerated().map { index, row in
            RegressionObservation(label: "\(index + 1)", dependentValue: Double(index * index), independentValues: row)
        }
    )
    return ForecastingRequest(model: .regression(model), method: .ordinaryLeastSquares)
}

private func expectOnlyError(
    _ code: String,
    at path: String,
    for request: ForecastingRequest,
    sourceLocation: SourceLocation = #_sourceLocation
) {
    let errors = ForecastingValidator.diagnostics(for: request).filter { $0.severity == .error }
    #expect(errors.map(\.code) == [code], sourceLocation: sourceLocation)
    #expect(errors.map(\.path) == [path], sourceLocation: sourceLocation)
}
