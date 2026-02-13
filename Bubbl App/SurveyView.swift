//
//  SurveyView.swift
//  Bubbl Internal
//
//  Created by Richard Omoyele on 14/11/2025.
//

import SwiftUI
import Bubbl

struct SurveyView: View {
    let questions: [SurveyQuestion]
    let notificationId: Int
    let locationId: Int

    @Environment(\.dismiss) private var dismiss
    @State private var answers: [Int: SurveyAnswerData] = [:]
    @State private var isSubmitting = false
    @State private var showingError = false
    @State private var errorMessage = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    ForEach(questions.sorted(by: { $0.position < $1.position }), id: \.id) { question in
                        QuestionCard(question: question, answer: binding(for: question.id))
                    }

                    Button(action: submitSurvey) {
                        if isSubmitting {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        } else {
                            Text("Submit")
                                .fontWeight(.semibold)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.accentColor)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                    .disabled(isSubmitting || !allQuestionsAnswered)
                    .opacity((isSubmitting || !allQuestionsAnswered) ? 0.6 : 1.0)
                }
                .padding()
            }
            .navigationTitle("Survey")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        trackDismissed()
                        dismiss()
                    }
                }
            }
        }
        .alert("Error", isPresented: $showingError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
        .onAppear {
            trackDelivered()
            trackCTAEngagement()
        }
    }

    // MARK: - Answer Binding

    private func binding(for questionId: Int) -> Binding<SurveyAnswerData> {
        Binding(
            get: { answers[questionId] ?? SurveyAnswerData() },
            set: { answers[questionId] = $0 }
        )
    }

    // MARK: - Validation

    private var allQuestionsAnswered: Bool {
        for question in questions {
            guard let answer = answers[question.id] else { return false }

            switch question.questionType {
            case .boolean, .rating, .number, .openEnded:
                if answer.value.isEmpty { return false }
            case .singleChoice:
                if answer.selectedChoices.isEmpty { return false }
            case .multipleChoice:
                if answer.selectedChoices.isEmpty { return false }
            case .slider:
                if answer.selectedChoices.isEmpty { return false }
            case .none:
                return false
            }
        }
        return true
    }

    // MARK: - Survey Submission

    private func submitSurvey() {
        isSubmitting = true

        // Convert answers to SurveyAnswer format
        let surveyAnswers: [SurveyAnswer] = answers.compactMap { questionId, answerData in
            guard let question = questions.first(where: { $0.id == questionId }) else { return nil }

            let choiceSelections = answerData.selectedChoices.isEmpty ? nil : answerData.selectedChoices.map { ChoiceSelection(choiceId: $0) }

            // Match Android value format for choice-based questions
            var valueToSend = answerData.value

            if question.questionType == .multipleChoice {
                // Android sends "YES" for MULTIPLE_CHOICE
                valueToSend = "YES"
            } else if question.questionType == .slider {
                // Android sends position index for SLIDER
                if let choiceId = answerData.selectedChoices.first,
                   let index = question.choices?.firstIndex(where: { $0.id == choiceId }) {
                    valueToSend = "\(index)"
                }
            }

            return SurveyAnswer(
                questionId: questionId,
                type: question.questionType?.rawValue ?? "",
                value: valueToSend,
                choice: choiceSelections
            )
        }

        BubblPlugin.shared.submitSurveyResponse(
            notificationId: "\(notificationId)",
            locationId: "\(locationId)",
            answers: surveyAnswers
        ) { result in
            isSubmitting = false

            switch result {
            case .success:
                dismiss()
            case .failure(let error):
                errorMessage = error.localizedDescription
                showingError = true
            }
        }
    }

    // MARK: - Event Tracking

    private func trackDelivered() {
        BubblPlugin.shared.trackSurveyEvent(
            notificationId: "\(notificationId)",
            locationId: "\(locationId)",
            activity: "notification_delivered"
        ) { _ in }
    }

    private func trackCTAEngagement() {
        BubblPlugin.shared.trackSurveyEvent(
            notificationId: "\(notificationId)",
            locationId: "\(locationId)",
            activity: "cta_engagement"
        ) { _ in }
    }

    private func trackDismissed() {
        BubblPlugin.shared.trackSurveyEvent(
            notificationId: "\(notificationId)",
            locationId: "\(locationId)",
            activity: "dismissed"
        ) { _ in }
    }
}

// MARK: - Answer Data Model

struct SurveyAnswerData {
    var value: String = ""
    var selectedChoices: [Int] = []
}

// MARK: - Question Card

struct QuestionCard: View {
    let question: SurveyQuestion
    @Binding var answer: SurveyAnswerData

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(question.question)
                .font(.headline)
                .foregroundColor(.primary)

            switch question.questionType {
            case .boolean:
                BooleanQuestionView(answer: $answer)
            case .number:
                NumberQuestionView(answer: $answer)
            case .openEnded:
                OpenEndedQuestionView(answer: $answer)
            case .rating:
                RatingQuestionView(answer: $answer)
            case .slider:
                SliderQuestionView(question: question, answer: $answer)
            case .singleChoice:
                SingleChoiceQuestionView(question: question, answer: $answer)
            case .multipleChoice:
                MultipleChoiceQuestionView(question: question, answer: $answer)
            case .none:
                Text("Unknown question type")
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(12)
    }
}

// MARK: - Question Type Views

struct BooleanQuestionView: View {
    @Binding var answer: SurveyAnswerData

    var body: some View {
        HStack(spacing: 16) {
            Button(action: { answer.value = "true" }) {
                Text("Yes")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(answer.value == "true" ? Color.accentColor : Color(UIColor.tertiarySystemGroupedBackground))
                    .foregroundColor(answer.value == "true" ? .white : .primary)
                    .cornerRadius(8)
            }

            Button(action: { answer.value = "false" }) {
                Text("No")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(answer.value == "false" ? Color.accentColor : Color(UIColor.tertiarySystemGroupedBackground))
                    .foregroundColor(answer.value == "false" ? .white : .primary)
                    .cornerRadius(8)
            }
        }
    }
}

struct NumberQuestionView: View {
    @Binding var answer: SurveyAnswerData

    var body: some View {
        TextField("Enter a number", text: $answer.value)
            .keyboardType(.numberPad)
            .textFieldStyle(.roundedBorder)
            .onChange(of: answer.value) { newValue in
                // Keep only digits
                answer.value = newValue.filter { $0.isNumber }
            }
    }
}

struct OpenEndedQuestionView: View {
    @Binding var answer: SurveyAnswerData

    var body: some View {
        TextEditor(text: $answer.value)
            .frame(minHeight: 100)
            .padding(4)
            .background(Color(UIColor.tertiarySystemGroupedBackground))
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color(UIColor.separator), lineWidth: 1)
            )
    }
}

struct RatingQuestionView: View {
    @Binding var answer: SurveyAnswerData

    var body: some View {
        HStack(spacing: 8) {
            ForEach(1...5, id: \.self) { rating in
                Button(action: { answer.value = "\(rating)" }) {
                    Image(systemName: Int(answer.value) ?? 0 >= rating ? "star.fill" : "star")
                        .font(.title2)
                        .foregroundColor(Int(answer.value) ?? 0 >= rating ? .yellow : .gray)
                }
            }
        }
    }
}

struct SliderQuestionView: View {
    let question: SurveyQuestion
    @Binding var answer: SurveyAnswerData

    var body: some View {
        VStack(spacing: 8) {
            ForEach(question.choices ?? [], id: \.id) { choice in
                Button(action: {
                    answer.selectedChoices = [choice.id]
                    // Value will be set to position index in submission logic
                    answer.value = "\(choice.id)"  // Temporary placeholder for validation
                }) {
                    HStack {
                        Text(choice.choice)
                            .foregroundColor(.primary)
                        Spacer()
                        if answer.selectedChoices.contains(choice.id) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.accentColor)
                        } else {
                            Image(systemName: "circle")
                                .foregroundColor(.gray)
                        }
                    }
                    .padding()
                    .background(answer.selectedChoices.contains(choice.id) ? Color.accentColor.opacity(0.1) : Color(UIColor.tertiarySystemGroupedBackground))
                    .cornerRadius(8)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct SingleChoiceQuestionView: View {
    let question: SurveyQuestion
    @Binding var answer: SurveyAnswerData

    var body: some View {
        VStack(spacing: 8) {
            ForEach(question.choices ?? [], id: \.id) { choice in
                Button(action: {
                    answer.selectedChoices = [choice.id]
                    answer.value = choice.choice
                }) {
                    HStack {
                        Text(choice.choice)
                            .foregroundColor(.primary)
                        Spacer()
                        Image(systemName: answer.selectedChoices.contains(choice.id) ? "circle.inset.filled" : "circle")
                            .foregroundColor(answer.selectedChoices.contains(choice.id) ? .accentColor : .gray)
                    }
                    .padding()
                    .background(answer.selectedChoices.contains(choice.id) ? Color.accentColor.opacity(0.1) : Color(UIColor.tertiarySystemGroupedBackground))
                    .cornerRadius(8)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct MultipleChoiceQuestionView: View {
    let question: SurveyQuestion
    @Binding var answer: SurveyAnswerData

    var body: some View {
        VStack(spacing: 8) {
            ForEach(question.choices ?? [], id: \.id) { choice in
                Button(action: {
                    if let index = answer.selectedChoices.firstIndex(of: choice.id) {
                        answer.selectedChoices.remove(at: index)
                    } else {
                        answer.selectedChoices.append(choice.id)
                    }
                    // Set any non-empty value to indicate answer exists (actual value "YES" set in submission)
                    answer.value = answer.selectedChoices.isEmpty ? "" : "YES"
                }) {
                    HStack {
                        Text(choice.choice)
                            .foregroundColor(.primary)
                        Spacer()
                        Image(systemName: answer.selectedChoices.contains(choice.id) ? "checkmark.square.fill" : "square")
                            .foregroundColor(answer.selectedChoices.contains(choice.id) ? .accentColor : .gray)
                    }
                    .padding()
                    .background(answer.selectedChoices.contains(choice.id) ? Color.accentColor.opacity(0.1) : Color(UIColor.tertiarySystemGroupedBackground))
                    .cornerRadius(8)
                }
                .buttonStyle(.plain)
            }
        }
    }
}
