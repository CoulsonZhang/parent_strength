import SwiftUI

struct PlaceCheckView: View {
    let back: () -> Void
    let next: () -> Void

    var body: some View {
        Page(back: back) { _ in
            VStack(alignment: .leading, spacing: 28) {
                Heading("\u{5148}\u{51c6}\u{5907}\u{597d}\u{8fd9}\u{51e0}\u{6837}")
                row("chair.fill", "\u{6905}\u{5b50}\u{9760}\u{5899}\u{653e}\u{7a33}")
                row("shoe.fill", "\u{7a7f}\u{9632}\u{6ed1}\u{7684}\u{978b}")
                row("dumbbell.fill", "\u{54d1}\u{94c3}\u{548c}\u{6c34}\u{653e}\u{5728}\u{684c}\u{4e0a}")
            }
            .padding(.top, 12)
        } footer: {
            Button("\u{90fd}\u{51c6}\u{5907}\u{597d}\u{4e86}", action: next).buttonStyle(.main(.enamel))
        }
    }

    private func row(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 32))
                .foregroundStyle(Color.enamel)
                .frame(width: 64, height: 64)
                .background(Color.enamelPale, in: RoundedRectangle(cornerRadius: 16))
                .accessibilityHidden(true)
            Text(text).type(28, .semibold)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct BodyCheckView: View {
    let minutes: Int
    /// Over 69: the reminder stays in view here, so the full page only has to come once a year.
    var remindDoctor = false
    let back: () -> Void
    let unwell: () -> Void
    let start: () -> Void

    var body: some View {
        Page(back: back) { _ in
            VStack(spacing: 20) {
                Note("今天约 \(minutes) 分钟，累了就歇。" + (remindDoctor ? "满 69 岁，建议先问过医生。" : ""))
                Heading("\u{4eca}\u{5929}\u{8eab}\u{4f53}\u{6709}\u{6ca1}\u{6709}\u{4e0d}\u{8212}\u{670d}\u{ff1f}")
                Note("\u{6bd4}\u{5982}\u{80f8}\u{53e3}\u{75db}\u{3001}\u{6c14}\u{77ed}\u{3001}\u{5934}\u{6655}\u{3001}\n\u{5173}\u{8282}\u{7279}\u{522b}\u{75bc}")
            }
            .padding(.top, 12)
        } footer: {
            Button(action: unwell) { Label("\u{6709}\u{70b9}\u{4e0d}\u{8212}\u{670d}", systemImage: "exclamationmark.triangle.fill") }
                .buttonStyle(.danger)
                .padding(.bottom, 8)
            Button("\u{6ca1}\u{6709}\u{ff0c}\u{5f00}\u{59cb}\u{8bad}\u{7ec3}", action: start).buttonStyle(.main(.enamel))
        }
    }
}

/// Shown when the user feels unwell, before or during a workout.
struct StopAndRestView: View {
    let duringWorkout: Bool
    let done: () -> Void
    @Environment(\.openURL) private var openURL
    @State private var cannotCall = false

    var body: some View {
        Page { _ in
            VStack(spacing: 20) {
                Heading(duringWorkout ? "\u{9a6c}\u{4e0a}\u{505c}\u{4e0b}\u{ff0c}\u{5750}\u{7a33}" : "\u{4eca}\u{5929}\u{5148}\u{4f11}\u{606f}")
                // First, so it stays visible at the largest text size on a small phone.
                Text("\u{5982}\u{679c}\u{80f8}\u{53e3}\u{75db}\u{3001}\u{5598}\u{4e0d}\u{4e0a}\u{6c14}\u{3001}\u{5feb}\u{8981}\u{6655}\u{5012}\u{ff0c}\u{9a6c}\u{4e0a}\u{6253} 120\u{3002}")
                    .type(28, .semibold)
                    .foregroundStyle(Color.warning)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Note("\u{5750}\u{4e0b}\u{6765}\u{6b47}\u{4e00}\u{6b47}\u{ff0c}\u{544a}\u{8bc9}\u{5bb6}\u{4eba}\u{4e00}\u{58f0}\u{3002}\u{4e0d}\u{8212}\u{670d}\u{4e00}\u{76f4}\u{4e0d}\u{597d}\u{ff0c}\u{8981}\u{53bb}\u{770b}\u{533b}\u{751f}\u{3002}")
                if cannotCall { Note("\u{8fd9}\u{53f0}\u{8bbe}\u{5907}\u{4e0d}\u{80fd}\u{6253}\u{7535}\u{8bdd}\u{ff0c}\u{8bf7}\u{7528}\u{522b}\u{7684}\u{7535}\u{8bdd}\u{62e8}\u{6253} 120\u{3002}") }
            }
            .padding(.top, 28)
        } footer: {
            Button {
                openURL(URL(string: "tel://120")!) { accepted in cannotCall = !accepted }
            } label: {
                Label("\u{62e8}\u{6253} 120", systemImage: "phone.fill")
            }
            .buttonStyle(.main(.warning))
            .padding(.bottom, 8)
            Button(duringWorkout ? "\u{597d}\u{ff0c}\u{4e0d}\u{7ec3}\u{4e86}" : "\u{597d}\u{ff0c}\u{4eca}\u{5929}\u{4e0d}\u{7ec3}", action: done).buttonStyle(.main(.neutral))
        }
    }
}
