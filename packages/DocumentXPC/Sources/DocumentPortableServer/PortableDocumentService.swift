import DocumentImportCore
import DocumentMessages
import DocumentXPC
import Foundation
import PlatformServices
import PhoneNumbers

public enum PortableDocumentService {
    private static let importer = DocumentImporter(formatPhone: formatPhone)

    public static func answer(_ request: IsolatedHelperRequest, isCancelled _: () -> Bool) -> Result<Data, IsolatedFailureCode> {
        guard let document = DocumentRequest(request.message, as: request.operation), let data = document.copyData() else { return .failure(.malformedInput) }
        switch document.kind {
        case .warmUp: return .success(Data())
        case let .text(format, lockdown) where format.isInlineMarkdown || format.sourceFormat == .html: return parse(.text(data, format, lockdown))
        case .native(.contact): return parse(.contact(data))
        case .native(.phone):
            guard data.count <= 16384, let source = String(data: data, encoding: .utf8),
                  let formatted = formatPhone(source), let reply = DocumentWire.encode(DocumentPhone(formatted: formatted)) else { return .failure(.malformedInput) }
            return .success(reply)
        case .text, .native, .receivedPDF, .naturalPDF, .recognize, .liftSubject: return .failure(.unsupportedInput)
        }
    }

    private static func formatPhone(_ source: String) -> String? {
        guard source.utf16.prefix(4097).count <= 4096 else { return nil }
        return PhoneNumber(source)?.international ?? source
    }

    private static func parse(_ request: DocumentImportRequest) -> Result<Data, IsolatedFailureCode> {
        let reply = importer.reply(to: request)
        if case .rejected = reply { return .failure(.malformedInput) }
        return .success(reply.encode())
    }
}
