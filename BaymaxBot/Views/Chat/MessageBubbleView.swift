import SwiftUI
import Foundation
import UIKit

struct MessageBubbleView: View {
    let message: Message

    var body: some View {
        VStack(alignment: message.role == .user ? .trailing : .leading, spacing: 4) {
            messageContent

            Text(message.timestamp, style: .time)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 4)
        }
        .frame(
            maxWidth: message.role == .user ? UIScreen.main.bounds.width * 0.75 : .infinity,
            alignment: message.role == .user ? .trailing : .leading
        )
        .frame(maxWidth: .infinity, alignment: message.role == .user ? .trailing : .leading)
    }

    private var messageContent: some View {
        Group {
            if message.role == .assistant {
                renderedMarkdown
            } else {
                userMessageText
            }
        }
    }

    private var renderedMarkdown: some View {
        VStack(alignment: .leading, spacing: 8) {
            MarkdownView(content: message.content)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var userMessageText: some View {
        VStack(alignment: .trailing, spacing: 8) {
            if let imageDataString = message.imageData,
               let imageData = Data(base64Encoded: imageDataString),
               let uiImage = UIImage(data: imageData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 200)
                    .cornerRadius(12)
            }

            if !message.content.isEmpty && message.content != "[图片]" && message.content != "[文件]" {
                Text(message.content)
            }

            if message.fileData != nil {
                HStack(spacing: 4) {
                    Image(systemName: "doc.fill")
                    Text("文件已发送")
                }
                .font(.caption)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color(.systemBackground))
        .foregroundStyle(.primary)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color(.separator), lineWidth: 1)
        )
    }

}

// MARK: - Simple Markdown Renderer

struct MarkdownView: View {
    let content: String

    var body: some View {
        Text(attributedString)
            .textSelection(.enabled)
            .font(.body)
            .lineSpacing(6)
    }

    private var attributedString: AttributedString {
        var result = AttributedString(content)

        // Code blocks first（避免被行内样式误匹配）
        result = applyCodeBlockStyle(to: result)

        // Bold: **text** or __text__
        result = applyMarkdownStyle(
            to: result,
            patterns: ["\\*\\*(.+?)\\*\\*", "__(.+?)__"],
            style: .bold
        )

        // Italic: *text* or _text_
        result = applyMarkdownStyle(
            to: result,
            patterns: ["\\*(.+?)\\*", "_(.+?)_"],
            style: .italic
        )

        // Inline code: `text`
        result = applyCodeStyle(to: result, pattern: "`(.+?)`")

        // Headers: # text
        result = applyHeaderStyle(to: result)

        // Links: [text](url)
        result = applyLinkStyle(to: result)

        return result
    }

    private func applyMarkdownStyle(
        to string: AttributedString,
        patterns: [String],
        style: MarkdownStyle
    ) -> AttributedString {
        var result = string
        for pattern in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else { continue }
            // 每次只替换一处再重新枚举，避免 replaceSubrange 后 Index 失效导致崩溃
            while true {
                let resultStr = String(result.characters)
                let range = NSRange(resultStr.startIndex..., in: resultStr)
                guard let match = regex.firstMatch(in: resultStr, options: [], range: range),
                      match.numberOfRanges > 1,
                      let fullRange = Self.attributedRange(nsRange: match.range, in: result, string: resultStr),
                      let contentRange = Self.attributedRange(nsRange: match.range(at: 1), in: result, string: resultStr) else { break }
                switch style {
                case .bold:
                    result[contentRange].font = .body.bold()
                case .italic:
                    result[contentRange].font = .body.italic()
                }
                let content = result[contentRange]
                result.replaceSubrange(fullRange, with: content)
            }
        }
        return result
    }

    private func applyCodeStyle(to string: AttributedString, pattern: String) -> AttributedString {
        var result = string
        let resultStr = String(result.characters)
        let regex = try? NSRegularExpression(pattern: pattern, options: [])
        let range = NSRange(resultStr.startIndex..., in: resultStr)

        regex?.enumerateMatches(in: resultStr, options: [], range: range) { match, _, _ in
            guard let match = match else { return }
            guard match.numberOfRanges > 1 else { return }

            let nsRange = match.range(at: 1)
            if let range = Self.attributedRange(nsRange: nsRange, in: result, string: resultStr) {
                var container = AttributeContainer()
                container.font = .system(.body, design: .monospaced)
                container.backgroundColor = Color(.systemGray6)
                container.foregroundColor = Color(.label)
                result[range].mergeAttributes(container)
            }
        }
        return result
    }

    private func applyCodeBlockStyle(to string: AttributedString) -> AttributedString {
        var result = string
        let resultStr = String(result.characters)
        let pattern = "```([\\s\\S]*?)```"
        let regex = try? NSRegularExpression(pattern: pattern, options: [])
        let range = NSRange(resultStr.startIndex..., in: resultStr)

        regex?.enumerateMatches(in: resultStr, options: [], range: range) { match, _, _ in
            guard let match = match else { return }
            guard match.numberOfRanges > 1 else { return }

            let nsRange = match.range(at: 1)
            if let range = Self.attributedRange(nsRange: nsRange, in: result, string: resultStr) {
                var container = AttributeContainer()
                container.font = .system(.caption, design: .monospaced)
                container.backgroundColor = Color(.systemGray5)
                result[range].mergeAttributes(container)
            }
        }
        return result
    }

    private func applyHeaderStyle(to string: AttributedString) -> AttributedString {
        var result = string
        let pattern = "^(#{1,6})\\s+(.+)$"
        let regex = try? NSRegularExpression(pattern: pattern, options: [.anchorsMatchLines])

        let resultStr = String(result.characters)
        let lines = resultStr.split(separator: "\n", omittingEmptySubsequences: false)
        var newLines: [AttributedString] = []

        for line in lines {
            let lineString = String(line)
            if let match = regex?.firstMatch(in: lineString, options: [], range: NSRange(lineString.startIndex..., in: lineString)) {
                let headerLevel = match.numberOfRanges - 1
                let headerText = (lineString as NSString).substring(with: match.range(at: 2))
                var attrString = AttributedString(headerText)

                switch headerLevel {
                case 1:
                    attrString.font = Font.title.bold()
                case 2:
                    attrString.font = Font.title2.bold()
                case 3:
                    attrString.font = Font.title3.bold()
                default:
                    attrString.font = Font.headline.bold()
                }
                newLines.append(attrString)
            } else {
                newLines.append(AttributedString(String(line)))
            }
        }

        // Join manually since AttributedString.joined() doesn't work as expected
        var final = AttributedString()
        for (index, line) in newLines.enumerated() {
            if index > 0 {
                final += AttributedString("\n")
            }
            final += line
        }
        return final
    }

    private func applyLinkStyle(to string: AttributedString) -> AttributedString {
        var result = string
        let resultStr = String(result.characters)
        let pattern = "\\[(.+?)\\]\\((.+?)\\)"
        let regex = try? NSRegularExpression(pattern: pattern, options: [])
        let range = NSRange(resultStr.startIndex..., in: resultStr)

        regex?.enumerateMatches(in: resultStr, options: [], range: range) { match, _, _ in
            guard let match = match else { return }
            guard match.numberOfRanges > 2 else { return }

            let textNsRange = match.range(at: 1)
            let urlNsRange = match.range(at: 2)

            if let textRange = Self.attributedRange(nsRange: textNsRange, in: result, string: resultStr),
               let urlRange = Self.attributedRange(nsRange: urlNsRange, in: result, string: resultStr),
               let url = URL(string: String(result[urlRange].characters)) {
                result[textRange].link = url
                var container = AttributeContainer()
                container.foregroundColor = .blue
                container.underlineStyle = .single
                result[textRange].mergeAttributes(container)
            }
        }
        return result
    }

    /// 将 NSString 的 NSRange 转为 AttributedString 的 Range（通过 String 桥接）
    private static func attributedRange(nsRange: NSRange, in attributed: AttributedString, string: String) -> Range<AttributedString.Index>? {
        guard let strRange = Range(nsRange, in: string) else { return nil }
        let low = string.distance(from: string.startIndex, to: strRange.lowerBound)
        let high = string.distance(from: string.startIndex, to: strRange.upperBound)
        let maxOffset = string.count
        guard let start = indexAt(characterOffset: low, in: attributed, maxOffset: maxOffset, string: string),
              let end = indexAt(characterOffset: high, in: attributed, maxOffset: maxOffset, string: string),
              start <= end else { return nil }
        return start..<end
    }

    /// 从 startIndex 前进 characterOffset 个字符得到的新 Index（通过 string 的 prefix + range(of:) 定位，避免依赖 indices）
    private static func indexAt(characterOffset: Int, in attributed: AttributedString, maxOffset: Int, string: String) -> AttributedString.Index? {
        guard characterOffset >= 0, characterOffset <= maxOffset else { return nil }
        if characterOffset == maxOffset { return attributed.endIndex }
        if characterOffset == 0 { return attributed.startIndex }
        let prefixStr = String(string.prefix(characterOffset))
        guard let range = attributed.range(of: prefixStr) else { return nil }
        return range.upperBound
    }

    private enum MarkdownStyle {
        case bold
        case italic
    }
}

#Preview {
    VStack(spacing: 16) {
        MessageBubbleView(
            message: Message(role: .user, content: "你好！这是一个测试消息。")
        )

        MessageBubbleView(
            message: Message(role: .assistant, content: "你好！我是 **BaymaxBot**，有什么可以帮你的吗？\n\n这是 `代码` 示例。")
        )
    }
    .padding()
}
