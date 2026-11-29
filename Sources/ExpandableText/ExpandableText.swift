//
//  ExpandableText.swift
//  ExpandableText
//
//  Created by ned on 23/02/23.
//

import Foundation
import SwiftUI

/**
An expandable text view that displays a truncated version of its contents with a "show more" button that expands the view to show the full contents.

 To create a new ExpandableText view, use the init method and provide the initial text string as a parameter. The text string will be automatically trimmed of any leading or trailing whitespace and newline characters.

Example usage with default parameters:
 ```swift
ExpandableText("Lorem ipsum dolor sit amet, consectetur adipiscing elit...")
    .font(.body)
    .foregroundColor(.primary)
    .lineLimit(3)
    .moreButtonText("more")
    .moreButtonColor(.accentColor)
    .expandAnimation(.default)
    .trimMultipleNewlinesWhenTruncated(true)
 ```
*/

public struct ExpandableText: View {

    @State private var isExpanded: Bool = false
    @State private var isTruncated: Bool = false

    @State private var intrinsicSize: CGSize = .zero
    @State private var truncatedSize: CGSize = .zero
    @State private var moreTextSize: CGSize = .zero

    private var attributedString: AttributedString?
    private var onTapGesture: (() -> Void)?
    private let text: String
    internal var font: Font = .body
    internal var color: Color? = nil
    internal var lineLimit: Int = 3
    internal var moreButtonText: String = "more"
    internal var lessButtonText: String = "Less"
    internal var moreButtonFont: Font?
    internal var moreButtonColor: Color = .accentColor
    internal var toggleButtonBackgroundColor: Color = .clear
    internal var expandAnimation: Animation? = nil
    internal var collapseEnabled: Bool = false
    internal var trimMultipleNewlinesWhenTruncated: Bool = true
    
    /**
     Initializes a new `ExpandableText` instance with the specified text string, trimmed of any leading or trailing whitespace and newline characters.
     - Parameter text: The initial text string to display in the `ExpandableText` view.
     - Returns: A new `ExpandableText` instance with the specified text string and trimming applied.
     */
    public init(_ text: String, onTapGesture: (() -> Void)? = nil) {
        self.text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        self.onTapGesture = onTapGesture
    }

    public init(
        _ text: String,
        expandAnimation: Animation,
        onTapGesture: (() -> Void)? = nil
    ) {
        self.text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        self.onTapGesture = onTapGesture
        self.expandAnimation = expandAnimation
    }

    public init(_ attributedString: AttributedString, onTapGesture: (() -> Void)? = nil) {
        self.attributedString = attributedString
        self.onTapGesture = onTapGesture
        self.text = String(attributedString.characters[...])
    }

    public init(
        _ attributedString: AttributedString,
        expandAnimation: Animation,
        onTapGesture: (() -> Void)? = nil
    ) {
        self.attributedString = attributedString
        self.onTapGesture = onTapGesture
        self.text = String(attributedString.characters[...])
        self.expandAnimation = expandAnimation
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if isExpanded {
                textView(lineLimit: nil)

                if shouldShowToggleButton {
                    HStack {
                        Spacer(minLength: 0)
                        toggleButton
                    }
                }
            } else {
                textView(lineLimit: lineLimit)
                    .applyingTruncationMask(size: moreTextSize, enabled: shouldShowMoreButton)
                    .modifier(OverlayAdapter(alignment: .trailingLastTextBaseline, view: {
                        if shouldShowToggleButton {
                            toggleButton
                        }
                    }))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            content
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .hidden()
                .readSize { size in
                    intrinsicSize = size
                    if !isExpanded {
                        isTruncated = truncatedSize != intrinsicSize
                    }
                }
        )
        // The mask must cover only the final text line. Vertical button padding
        // would make its measured height erase glyphs on the preceding line.
        .background(
            Text(toggleMeasureText)
                .font(moreButtonFont ?? font)
                .padding(.horizontal, 6)
                .hidden()
                .readSize { moreTextSize = $0 }
        )
        .animation(expandAnimation, value: isExpanded)
    }
    
    private var content: some View {
        if let attributedString = attributedString {
            AnyView(
                Text(attributedString)
                    .font(font)
                    .applyForegroundColorIfNeeded(color)
                    .frame(maxWidth: .infinity, alignment: .leading)
            )
        } else {
            AnyView(
                Text(.init(
                    trimMultipleNewlinesWhenTruncated
                    ? (shouldShowMoreButton ? textTrimmingDoubleNewlines : text)
                    : text
                ))
                .font(font)
                .applyForegroundColorIfNeeded(color)
                .frame(maxWidth: .infinity, alignment: .leading)
            )
        }
    }

    private var toggleButton: some View {
        Button {
            toggleExpanded()
        } label: {
            Text(toggleButtonText)
                .font(moreButtonFont ?? font)
                .foregroundColor(moreButtonColor)
                .padding(.horizontal, 6)
                .background(toggleButtonBackgroundColor)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func textView(lineLimit: Int?) -> some View {
        content
            .lineLimit(lineLimit)
            .contentShape(Rectangle())
            .onTapGesture {
                if let onTapGesture {
                    onTapGesture()
                } else if isExpanded && collapseEnabled {
                    toggleExpanded()
                }
            }
            .readSize { size in
                truncatedSize = size
                if !isExpanded {
                    isTruncated = truncatedSize != intrinsicSize
                }
            }
    }

    private var shouldShowMoreButton: Bool {
        !isExpanded && isTruncated
    }

    private var shouldShowToggleButton: Bool {
        isTruncated
    }

    private var toggleButtonText: String {
        isExpanded ? lessButtonText : moreButtonText
    }

    private var toggleMeasureText: String {
        moreButtonText.count >= lessButtonText.count ? moreButtonText : lessButtonText
    }

    private var textTrimmingDoubleNewlines: String {
        text.replacingOccurrences(of: #"\n\s*\n"#, with: "\n", options: .regularExpression)
    }

    private func toggleExpanded() {
        isExpanded.toggle()
    }
}

private extension View {
    @ViewBuilder
    func applyForegroundColorIfNeeded(_ color: Color?) -> some View {
        if let color = color {
            if #available(iOS 15.0, *) {
                self.foregroundStyle(color)
            } else {
                self.foregroundColor(color)
            }
        } else {
            self
        }
    }
}
#if DEBUG
struct ExpandableText_Previews: PreviewProvider {
    static var previews: some View {
        ExpandableText(
            "Lorem ipsum dolor sit amet, consectetur adipiscing elit. Integer in augue ut ipsum euismod volutpat. Praesent non justo sed nisl feugiat posuere."
        )
            .font(.body)
            .lineLimit(3)
            .moreButtonText("more")
            .lessButtonText("less")
            .moreButtonColor(.blue)
            .padding()
            .previewLayout(.sizeThatFits)
    }
}

struct ExpandableTextTwo_Previews: PreviewProvider {
    static var previews: some View {
        ExpandableText(
            "Lorem ipsum dolor sit amet, consectetur adipiscing elit. Integer in augue ut ipsum euismod volutpat. Praesent non justo sed nisl feugiat posuere plus more text added here and."
        )
            .font(.body)
            .lineLimit(3)
            .moreButtonText("more")
            .lessButtonText("less")
            .moreButtonColor(.blue)
            .padding()
            .previewLayout(.sizeThatFits)
    }
}
#endif

