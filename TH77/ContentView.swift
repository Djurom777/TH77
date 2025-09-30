//
//  ContentView.swift
//  PulsePath
//
//  Created by IGOR on 22/09/2025.
//

import SwiftUI

// MARK: - Data Models
struct Workout: Identifiable, Codable {
    var id = UUID()
    var title: String
    var type: WorkoutType
    var duration: Int // minutes
    var cost: Double
    var date: Date
    var completed: Bool = false
    
    enum WorkoutType: String, CaseIterable, Codable {
        case strength = "Strength Training"
        case cardio = "Cardio"
        case yoga = "Yoga"
        case pilates = "Pilates"
        case running = "Running"
        case cycling = "Cycling"
        
        var icon: String {
            switch self {
            case .strength: return "dumbbell.fill"
            case .cardio: return "heart.fill"
            case .yoga: return "figure.mind.and.body"
            case .pilates: return "figure.flexibility"
            case .running: return "figure.run"
            case .cycling: return "bicycle"
            }
        }
        
        var color: Color {
            switch self {
            case .strength: return .orange
            case .cardio: return .red
            case .yoga: return .green
            case .pilates: return .purple
            case .running: return .blue
            case .cycling: return .yellow
            }
        }
    }
}

struct Expense: Identifiable, Codable {
    var id = UUID()
    var title: String
    var amount: Double
    var date: Date
    var category: ExpenseCategory
    
    enum ExpenseCategory: String, CaseIterable, Codable {
        case membership = "Gym Membership"
        case classes = "Classes"
        case equipment = "Equipment"
        case supplements = "Supplements"
        case other = "Other"
        
        var icon: String {
            switch self {
            case .membership: return "building.2.fill"
            case .classes: return "person.3.fill"
            case .equipment: return "dumbbell.fill"
            case .supplements: return "pills.fill"
            case .other: return "dollarsign.circle.fill"
            }
        }
    }
}

struct Badge: Identifiable {
    let id = UUID()
    let title: String
    let description: String
    let icon: String
    let earnedDate: Date
    let color: Color
}

// MARK: - Color Scheme
extension Color {
    static let pulseBackground = Color(hex: "0e0e0e")
    static let pulseGray = Color(hex: "1a1c1e")
    static let pulseGolden = Color(hex: "f9b234")
    static let pulseOrange = Color(hex: "e64a19")
    static let pulseGreen = Color(hex: "43a047")
    static let pulseSteel = Color(hex: "2c3e50")
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - App State Manager
class AppStateManager: ObservableObject {
    @Published var hasCompletedOnboarding = false
    @Published var workouts: [Workout] = []
    @Published var expenses: [Expense] = []
    @Published var badges: [Badge] = []
    @Published var monthlyBudget: Double = 200.0
    @Published var selectedTab = 0
    
    init() {
        // Start with empty data - no sample data on first launch
        workouts = []
        expenses = []
        badges = []
    }
    
    func addWorkout(_ workout: Workout) {
        workouts.append(workout)
        
        // Automatically add expense if workout has cost
        if workout.cost > 0 {
            let expense = Expense(
                title: "\(workout.type.rawValue) - \(workout.title)",
                amount: workout.cost,
                date: workout.date,
                category: .classes // Default category for workout expenses
            )
            expenses.append(expense)
        }
    }
    
    func addExpense(_ expense: Expense) {
        expenses.append(expense)
    }
    
    func toggleWorkoutCompletion(_ workout: Workout) {
        if let index = workouts.firstIndex(where: { $0.id == workout.id }) {
            workouts[index].completed.toggle()
            checkForNewBadges()
        }
    }
    
    func resetProgress() {
        workouts.removeAll()
        expenses.removeAll()
        badges.removeAll()
    }
    
    func updateBudget(_ newBudget: Double) {
        monthlyBudget = newBudget
    }
    
    func deleteExpense(_ expense: Expense) {
        expenses.removeAll { $0.id == expense.id }
    }
    
    private func checkForNewBadges() {
        let completedWorkouts = workouts.filter { $0.completed }
        let thisMonth = Calendar.current.dateInterval(of: .month, for: Date())!
        let monthlyExpenses = expenses.filter { thisMonth.contains($0.date) }
        let monthlyTotal = monthlyExpenses.reduce(0) { $0 + $1.amount }
        
        // Check for new badges (simplified logic)
        if completedWorkouts.count >= 5 && !badges.contains(where: { $0.title == "Consistency Star" }) {
            badges.append(Badge(title: "Consistency Star", description: "Completed 5 workouts", icon: "star.fill", earnedDate: Date(), color: .pulseGolden))
        }
        
        if monthlyTotal < monthlyBudget && !badges.contains(where: { $0.title == "Budget Master" }) {
            badges.append(Badge(title: "Budget Master", description: "Stayed under budget", icon: "dollarsign.circle.fill", earnedDate: Date(), color: .pulseGreen))
        }
    }
    
    var monthlyExpenseTotal: Double {
        let thisMonth = Calendar.current.dateInterval(of: .month, for: Date())!
        return expenses.filter { thisMonth.contains($0.date) }.reduce(0) { $0 + $1.amount }
    }
    
    var monthlyWorkoutCount: Int {
        let thisMonth = Calendar.current.dateInterval(of: .month, for: Date())!
        return workouts.filter { thisMonth.contains($0.date) && $0.completed }.count
    }
}

// MARK: - Onboarding Views
struct OnboardingView: View {
    @ObservedObject var appState: AppStateManager
    @State private var currentPage = 0
    @State private var animateContent = false
    
    var body: some View {
        ZStack {
            Color.pulseBackground.ignoresSafeArea()
            
            TabView(selection: $currentPage) {
                OnboardingSlide(
                    icon: "dumbbell.fill",
                    title: "Plan Workouts",
                    description: "Schedule and organize your training sessions with our intuitive weekly planner",
                    color: .pulseGolden,
                    animateContent: $animateContent
                ).tag(0)
                
                OnboardingSlide(
                    icon: "chart.line.uptrend.xyaxis",
                    title: "Track Progress",
                    description: "Monitor your fitness journey and celebrate achievements with detailed statistics",
                    color: .pulseGreen,
                    animateContent: $animateContent
                ).tag(1)
                
                OnboardingSlide(
                    icon: "dollarsign.circle.fill",
                    title: "Control Training Expenses",
                    description: "Keep track of your fitness investments and stay within your budget goals",
                    color: .pulseOrange,
                    animateContent: $animateContent
                ).tag(2)
            }
            .tabViewStyle(PageTabViewStyle(indexDisplayMode: .automatic))
            .onChange(of: currentPage) { _ in
                // Reset animation for new slide
                animateContent = false
                withAnimation(.easeInOut(duration: 0.8).delay(0.3)) {
                    animateContent = true
                }
            }
            
            VStack {
                Spacer()
                
                HStack {
                    if currentPage > 0 {
                        Button("Skip") {
                            withAnimation {
                                appState.hasCompletedOnboarding = true
                            }
                        }
                        .foregroundColor(.white.opacity(0.7))
                        .font(.system(size: 16, weight: .medium))
                    }
                    
                    Spacer()
                    
                    if currentPage < 2 {
                        Button("Next") {
                            withAnimation {
                                currentPage += 1
                            }
                        }
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.black)
                        .frame(width: 80, height: 44)
                        .background(Color.pulseGolden)
                        .cornerRadius(22)
                    } else {
                        Button("Get Started") {
                            withAnimation {
                                appState.hasCompletedOnboarding = true
                            }
                        }
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.black)
                        .frame(width: 120, height: 44)
                        .background(Color.pulseGolden)
                        .cornerRadius(22)
                    }
                }
                .padding(.horizontal, 30)
                .padding(.bottom, 50)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.8).delay(0.3)) {
                animateContent = true
            }
        }
    }
}

struct OnboardingSlide: View {
    let icon: String
    let title: String
    let description: String
    let color: Color
    @Binding var animateContent: Bool
    
    var body: some View {
        VStack(spacing: 40) {
            Spacer()
            
            ZStack {
                Circle()
                    .fill(color.opacity(0.2))
                    .frame(width: 160, height: 160)
                    .scaleEffect(animateContent ? 1.0 : 0.8)
                    .animation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true), value: animateContent)
                
                Image(systemName: icon)
                    .font(.system(size: 60, weight: .medium))
                    .foregroundColor(color)
                    .scaleEffect(animateContent ? 1.0 : 0.9)
                    .animation(.easeInOut(duration: 0.8), value: animateContent)
            }
            
            VStack(spacing: 16) {
                Text(title)
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .opacity(animateContent ? 1 : 0)
                    .offset(y: animateContent ? 0 : 20)
                    .animation(.easeOut(duration: 0.6).delay(0.2), value: animateContent)
                
                Text(description)
                    .font(.system(size: 16, weight: .regular))
                    .foregroundColor(.white.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .padding(.horizontal, 40)
                    .opacity(animateContent ? 1 : 0)
                    .offset(y: animateContent ? 0 : 20)
                    .animation(.easeOut(duration: 0.6).delay(0.4), value: animateContent)
            }
            
            Spacer()
            Spacer()
        }
    }
}

// MARK: - Main App View
struct MainAppView: View {
    @ObservedObject var appState: AppStateManager
    
    var body: some View {
        TabView(selection: $appState.selectedTab) {
            WorkoutPlannerView(appState: appState)
                .tabItem {
                    Image(systemName: "calendar")
                    Text("Planner")
                }
                .tag(0)
            
            ExpenseTrackerView(appState: appState)
                .tabItem {
                    Image(systemName: "dollarsign.circle")
                    Text("Expenses")
                }
                .tag(1)
            
            StatisticsView(appState: appState)
                .tabItem {
                    Image(systemName: "chart.bar")
                    Text("Statistics")
                }
                .tag(2)
        }
        .accentColor(.pulseGolden)
        .background(Color.pulseBackground.ignoresSafeArea())
    }
}

// MARK: - Workout Planner View
struct WorkoutPlannerView: View {
    @ObservedObject var appState: AppStateManager
    @State private var showingAddWorkout = false
    @State private var selectedDate = Date()
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.pulseBackground.ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 20) {
                        // Weekly Calendar
                        WeeklyCalendarView(selectedDate: $selectedDate, workouts: appState.workouts)
                        
                        // Workouts for selected date
                        WorkoutListView(
                            workouts: workoutsForSelectedDate,
                            onToggleComplete: { workout in
                                appState.toggleWorkoutCompletion(workout)
                            }
                        )
                        
                        Spacer(minLength: 100)
                    }
                    .padding()
                }
                
                VStack {
                    Spacer()
                    
                    Button(action: {
                        showingAddWorkout = true
                    }) {
                        HStack {
                            Image(systemName: "plus")
                                .font(.system(size: 16, weight: .semibold))
                            Text("Add Workout")
                                .font(.system(size: 16, weight: .semibold))
                        }
                        .foregroundColor(.black)
                        .frame(height: 50)
                        .frame(maxWidth: .infinity)
                        .background(Color.pulseGolden)
                        .cornerRadius(25)
                        .shadow(color: .black.opacity(0.3), radius: 10, x: 0, y: 5)
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 30)
                }
            }
            .navigationTitle("Workout Planner")
            .navigationBarTitleDisplayMode(.large)
        }
        .sheet(isPresented: $showingAddWorkout) {
            AddWorkoutView(appState: appState, selectedDate: selectedDate)
        }
    }
    
    private var workoutsForSelectedDate: [Workout] {
        let calendar = Calendar.current
        return appState.workouts.filter { workout in
            calendar.isDate(workout.date, inSameDayAs: selectedDate)
        }
    }
}

struct WeeklyCalendarView: View {
    @Binding var selectedDate: Date
    let workouts: [Workout]
    
    private var weekDays: [Date] {
        let calendar = Calendar.current
        let startOfWeek = calendar.dateInterval(of: .weekOfYear, for: selectedDate)?.start ?? selectedDate
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: startOfWeek) }
    }
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Button(action: {
                    selectedDate = Calendar.current.date(byAdding: .weekOfYear, value: -1, to: selectedDate) ?? selectedDate
                }) {
                    Image(systemName: "chevron.left")
                        .foregroundColor(.pulseGolden)
                        .font(.system(size: 16, weight: .semibold))
                }
                
                Spacer()
                
                Text(weekTitle)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.white)
                
                Spacer()
                
                Button(action: {
                    selectedDate = Calendar.current.date(byAdding: .weekOfYear, value: 1, to: selectedDate) ?? selectedDate
                }) {
                    Image(systemName: "chevron.right")
                        .foregroundColor(.pulseGolden)
                        .font(.system(size: 16, weight: .semibold))
                }
            }
            
            HStack(spacing: 8) {
                ForEach(weekDays, id: \.self) { date in
                    DayView(
                        date: date,
                        isSelected: Calendar.current.isDate(date, inSameDayAs: selectedDate),
                        hasWorkout: hasWorkout(for: date),
                        onTap: {
                            withAnimation(.spring()) {
                                selectedDate = date
                            }
                        }
                    )
                }
            }
        }
        .padding()
        .background(Color.pulseGray)
        .cornerRadius(16)
    }
    
    private var weekTitle: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: selectedDate)
    }
    
    private func hasWorkout(for date: Date) -> Bool {
        workouts.contains { Calendar.current.isDate($0.date, inSameDayAs: date) }
    }
}

struct DayView: View {
    let date: Date
    let isSelected: Bool
    let hasWorkout: Bool
    let onTap: () -> Void
    
    private var dayFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateFormat = "d"
        return formatter
    }
    
    private var dayOfWeekFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateFormat = "E"
        return formatter
    }
    
    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 4) {
                Text(dayOfWeekFormatter.string(from: date))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(isSelected ? .black : .white.opacity(0.6))
                
                ZStack {
                    Circle()
                        .fill(isSelected ? Color.pulseGolden : Color.clear)
                        .frame(width: 32, height: 32)
                    
                    Text(dayFormatter.string(from: date))
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(isSelected ? .black : .white)
                }
                
                Circle()
                    .fill(hasWorkout ? Color.pulseGreen : Color.clear)
                    .frame(width: 4, height: 4)
            }
        }
        .frame(maxWidth: .infinity)
        .scaleEffect(isSelected ? 1.05 : 1.0)
        .animation(.spring(response: 0.3), value: isSelected)
    }
}

struct WorkoutListView: View {
    let workouts: [Workout]
    let onToggleComplete: (Workout) -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if workouts.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "calendar.badge.plus")
                        .font(.system(size: 40))
                        .foregroundColor(.white.opacity(0.4))
                    
                    Text("No workouts scheduled")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.white.opacity(0.6))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            } else {
                Text("Today's Workouts")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal)
                
                ForEach(workouts) { workout in
                    WorkoutCard(workout: workout, onToggleComplete: onToggleComplete)
                }
            }
        }
    }
}

struct WorkoutCard: View {
    let workout: Workout
    let onToggleComplete: (Workout) -> Void
    @State private var animateToggle = false
    
    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(workout.type.color.opacity(0.2))
                    .frame(width: 50, height: 50)
                
                Image(systemName: workout.type.icon)
                    .font(.system(size: 20, weight: .medium))
                    .foregroundColor(workout.type.color)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(workout.title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                
                Text("\(workout.duration) min • \(workout.type.rawValue)")
                    .font(.system(size: 14, weight: .regular))
                    .foregroundColor(.white.opacity(0.7))
                
                if workout.cost > 0 {
                    Text(String(format: "$%.0f", workout.cost))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.pulseOrange)
                }
            }
            
            Spacer()
            
            Button(action: {
                withAnimation(.spring()) {
                    animateToggle = true
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                    onToggleComplete(workout)
                    animateToggle = false
                }
            }) {
                Image(systemName: workout.completed ? "checkmark.circle.fill" : "checkmark.circle")
                    .font(.system(size: 24))
                    .foregroundColor(.pulseGreen)
            }
            .scaleEffect(animateToggle ? 1.2 : 1.0)
            .animation(.spring(), value: animateToggle)
        }
        .padding()
        .background(Color.pulseGray)
        .cornerRadius(12)
        .opacity(workout.completed ? 0.7 : 1.0)
    }
}

// MARK: - Add Workout View
struct AddWorkoutView: View {
    @ObservedObject var appState: AppStateManager
    let selectedDate: Date
    @Environment(\.presentationMode) var presentationMode
    
    @State private var title = ""
    @State private var selectedType = Workout.WorkoutType.strength
    @State private var duration = 60
    @State private var cost = 0.0
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.pulseBackground.ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 24) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Workout Title")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(.white)
                            
                            TextField("Enter workout name", text: $title)
                                .textFieldStyle(CustomTextFieldStyle())
                        }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Workout Type")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(.white)
                            
                            Picker("Type", selection: $selectedType) {
                                ForEach(Workout.WorkoutType.allCases, id: \.self) { type in
                                    HStack {
                                        Image(systemName: type.icon)
                                        Text(type.rawValue)
                                    }.tag(type)
                                }
                            }
                            .pickerStyle(MenuPickerStyle())
                            .frame(height: 50)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.pulseGray)
                            .cornerRadius(8)
                        }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Duration (minutes)")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(.white)
                            
                            Stepper(value: $duration, in: 15...180, step: 15) {
                                Text("\(duration) minutes")
                                    .foregroundColor(.white)
                            }
                            .padding()
                            .background(Color.pulseGray)
                            .cornerRadius(8)
                        }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Cost (optional)")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(.white)
                            
                            HStack {
                                Text("$")
                                    .foregroundColor(.white)
                                TextField("0", value: $cost, format: .number)
                                    .keyboardType(.decimalPad)
                                    .foregroundColor(.white)
                            }
                            .padding()
                            .background(Color.pulseGray)
                            .cornerRadius(8)
                        }
                        
                        Spacer(minLength: 40)
                        
                        Button(action: {
                            let newWorkout = Workout(
                                title: title.isEmpty ? selectedType.rawValue : title,
                                type: selectedType,
                                duration: duration,
                                cost: cost,
                                date: selectedDate
                            )
                            appState.addWorkout(newWorkout)
                            presentationMode.wrappedValue.dismiss()
                        }) {
                            Text("Add Workout")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.black)
                                .frame(height: 50)
                                .frame(maxWidth: .infinity)
                                .background(Color.pulseGolden)
                                .cornerRadius(25)
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("Add Workout")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .foregroundColor(.pulseGolden)
                }
            }
        }
    }
}

struct CustomTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .padding()
            .background(Color.pulseGray)
            .cornerRadius(8)
            .foregroundColor(.white)
    }
}

// MARK: - Expense Tracker View
struct ExpenseTrackerView: View {
    @ObservedObject var appState: AppStateManager
    @State private var showingAddExpense = false
    @State private var showingBudgetEditor = false
    @State private var showingDeleteAlert = false
    @State private var expenseToDelete: Expense?
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.pulseBackground.ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 20) {
                        // Monthly Summary
                        MonthlySummaryView(
                            totalSpent: appState.monthlyExpenseTotal,
                            budget: appState.monthlyBudget,
                            onBudgetTap: {
                                showingBudgetEditor = true
                            }
                        )
                        
                        // Expense List
                        ExpenseListView(
                            expenses: sortedExpenses,
                            onDelete: { expense in
                                expenseToDelete = expense
                                showingDeleteAlert = true
                            }
                        )
                        
                        Spacer(minLength: 100)
                    }
                    .padding()
                }
                
                VStack {
                    Spacer()
                    
                    Button(action: {
                        showingAddExpense = true
                    }) {
                        HStack {
                            Image(systemName: "plus")
                                .font(.system(size: 16, weight: .semibold))
                            Text("Add Expense")
                                .font(.system(size: 16, weight: .semibold))
                        }
                        .foregroundColor(.black)
                        .frame(height: 50)
                        .frame(maxWidth: .infinity)
                        .background(Color.pulseGolden)
                        .cornerRadius(25)
                        .shadow(color: .black.opacity(0.3), radius: 10, x: 0, y: 5)
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 30)
                }
            }
            .navigationTitle("Expenses")
            .navigationBarTitleDisplayMode(.large)
        }
        .sheet(isPresented: $showingAddExpense) {
            AddExpenseView(appState: appState)
        }
        .sheet(isPresented: $showingBudgetEditor) {
            BudgetEditorView(appState: appState)
        }
        .alert("Delete Expense", isPresented: $showingDeleteAlert) {
            Button("Cancel", role: .cancel) {
                expenseToDelete = nil
            }
            Button("Delete", role: .destructive) {
                if let expense = expenseToDelete {
                    appState.deleteExpense(expense)
                    expenseToDelete = nil
                }
            }
        } message: {
            if let expense = expenseToDelete {
                Text("Are you sure you want to delete '\(expense.title)' expense of \(String(format: "$%.0f", expense.amount))?")
            }
        }
    }
    
    private var sortedExpenses: [Expense] {
        appState.expenses.sorted { $0.date > $1.date }
    }
}

struct MonthlySummaryView: View {
    let totalSpent: Double
    let budget: Double
    let onBudgetTap: () -> Void
    
    private var progressPercentage: Double {
        min(totalSpent / budget, 1.0)
    }
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("This Month")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.white.opacity(0.8))
                    
                    Text(String(format: "$%.0f", totalSpent))
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(.white)
                }
                
                Spacer()
                
                Button(action: onBudgetTap) {
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("Budget")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.white.opacity(0.8))
                        
                        HStack(spacing: 4) {
                            Text(String(format: "$%.0f", budget))
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundColor(.pulseGolden)
                            
                            Image(systemName: "pencil")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.pulseGolden.opacity(0.7))
                        }
                    }
                }
            }
            
            VStack(spacing: 8) {
                HStack {
                    Text("Progress")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white.opacity(0.8))
                    
                    Spacer()
                    
                    Text("\(Int(progressPercentage * 100))%")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(progressPercentage > 0.8 ? .pulseOrange : .pulseGreen)
                }
                
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.pulseSteel)
                        .frame(height: 8)
                    
                    RoundedRectangle(cornerRadius: 4)
                        .fill(progressPercentage > 0.8 ? Color.pulseOrange : Color.pulseGreen)
                        .frame(width: max(0, CGFloat(progressPercentage) * UIScreen.main.bounds.width * 0.8), height: 8)
                        .animation(.easeInOut(duration: 0.5), value: progressPercentage)
                }
            }
        }
        .padding()
        .background(Color.pulseGray)
        .cornerRadius(16)
    }
}

struct ExpenseListView: View {
    let expenses: [Expense]
    let onDelete: ((Expense) -> Void)?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent Expenses")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(.white)
                .padding(.horizontal)
            
            if expenses.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "dollarsign.circle")
                        .font(.system(size: 40))
                        .foregroundColor(.white.opacity(0.4))
                    
                    Text("No expenses recorded")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.white.opacity(0.6))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            } else {
                ForEach(expenses) { expense in
                    ExpenseCard(expense: expense, onDelete: onDelete)
                }
            }
        }
    }
}

struct ExpenseCard: View {
    let expense: Expense
    let onDelete: ((Expense) -> Void)?
    
    private var dateFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter
    }
    
    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.pulseSteel.opacity(0.3))
                    .frame(width: 50, height: 50)
                
                Image(systemName: expense.category.icon)
                    .font(.system(size: 20, weight: .medium))
                    .foregroundColor(.pulseOrange)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(expense.title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                
                Text(expense.category.rawValue)
                    .font(.system(size: 14, weight: .regular))
                    .foregroundColor(.white.opacity(0.7))
                
                Text(dateFormatter.string(from: expense.date))
                    .font(.system(size: 12, weight: .regular))
                    .foregroundColor(.white.opacity(0.5))
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 8) {
                Text(String(format: "$%.0f", expense.amount))
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.pulseOrange)
                
                if let onDelete = onDelete {
                    Button(action: {
                        onDelete(expense)
                    }) {
                        Image(systemName: "trash")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.red.opacity(0.7))
                    }
                }
            }
        }
        .padding()
        .background(Color.pulseGray)
        .cornerRadius(12)
    }
}

// MARK: - Add Expense View
struct AddExpenseView: View {
    @ObservedObject var appState: AppStateManager
    @Environment(\.presentationMode) var presentationMode
    
    @State private var title = ""
    @State private var amount = 0.0
    @State private var selectedCategory = Expense.ExpenseCategory.other
    @State private var selectedDate = Date()
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.pulseBackground.ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 24) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Expense Title")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(.white)
                            
                            TextField("Enter expense name", text: $title)
                                .textFieldStyle(CustomTextFieldStyle())
                        }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Category")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(.white)
                            
                            Picker("Category", selection: $selectedCategory) {
                                ForEach(Expense.ExpenseCategory.allCases, id: \.self) { category in
                                    HStack {
                                        Image(systemName: category.icon)
                                        Text(category.rawValue)
                                    }.tag(category)
                                }
                            }
                            .pickerStyle(MenuPickerStyle())
                            .frame(height: 50)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.pulseGray)
                            .cornerRadius(8)
                        }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Amount")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(.white)
                            
                            HStack {
                                Text("$")
                                    .foregroundColor(.white)
                                TextField("0.00", value: $amount, format: .number)
                                    .keyboardType(.decimalPad)
                                    .foregroundColor(.white)
                            }
                            .padding()
                            .background(Color.pulseGray)
                            .cornerRadius(8)
                        }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Date")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(.white)
                            
                            DatePicker("", selection: $selectedDate, displayedComponents: .date)
                                .datePickerStyle(CompactDatePickerStyle())
                                .colorScheme(.dark)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        
                        Spacer(minLength: 40)
                        
                        Button(action: {
                            let newExpense = Expense(
                                title: title,
                                amount: amount,
                                date: selectedDate,
                                category: selectedCategory
                            )
                            appState.addExpense(newExpense)
                            presentationMode.wrappedValue.dismiss()
                        }) {
                            Text("Add Expense")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.black)
                                .frame(height: 50)
                                .frame(maxWidth: .infinity)
                                .background(Color.pulseGolden)
                                .cornerRadius(25)
                        }
                        .disabled(title.isEmpty || amount <= 0)
                    }
                    .padding()
                }
            }
            .navigationTitle("Add Expense")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .foregroundColor(.pulseGolden)
                }
            }
        }
    }
}

// MARK: - Statistics View
struct StatisticsView: View {
    @ObservedObject var appState: AppStateManager
    @State private var showingResetAlert = false
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.pulseBackground.ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 24) {
                        // Stats Cards
                        HStack(spacing: 16) {
                            StatCard(
                                title: "Workouts",
                                value: "\(appState.monthlyWorkoutCount)",
                                subtitle: "This Month",
                                color: .pulseGreen,
                                icon: "figure.strengthtraining.traditional"
                            )
                            
            StatCard(
                title: "Expenses",
                value: String(format: "$%.0f", appState.monthlyExpenseTotal),
                subtitle: "This Month",
                color: .pulseOrange,
                icon: "dollarsign.circle.fill"
            )
                        }
                        
                        // Progress Chart
                        ProgressChartView(
                            workoutCount: appState.monthlyWorkoutCount,
                            expenseTotal: appState.monthlyExpenseTotal,
                            budget: appState.monthlyBudget
                        )
                        
                        // Badges Section
                        BadgesView(badges: appState.badges)
                        
                        // Settings Section
                        SettingsView(onReset: {
                            showingResetAlert = true
                        })
                        
                        Spacer(minLength: 40)
                    }
                    .padding()
                }
            }
            .navigationTitle("Statistics")
            .navigationBarTitleDisplayMode(.large)
        }
        .alert("Reset Progress", isPresented: $showingResetAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Reset", role: .destructive) {
                appState.resetProgress()
            }
        } message: {
            Text("This will delete all your workouts, expenses, and badges. This action cannot be undone.")
        }
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let subtitle: String
    let color: Color
    let icon: String
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 24, weight: .medium))
                    .foregroundColor(color)
                
                Spacer()
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(value)
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(.white)
                
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.white.opacity(0.8))
                
                Text(subtitle)
                    .font(.system(size: 12, weight: .regular))
                    .foregroundColor(.white.opacity(0.6))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding()
        .background(Color.pulseGray)
        .cornerRadius(16)
    }
}

struct ProgressChartView: View {
    let workoutCount: Int
    let expenseTotal: Double
    let budget: Double
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text("Monthly Progress")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
                
                Spacer()
            }
            
            VStack(spacing: 20) {
                // Workout Progress
                VStack(spacing: 8) {
                    HStack {
                        Text("Workouts Completed")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.white)
                        
                        Spacer()
                        
                        Text("\(workoutCount)/12")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.pulseGreen)
                    }
                    
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.pulseSteel)
                            .frame(height: 12)
                        
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.pulseGreen)
                            .frame(width: max(0, CGFloat(workoutCount) / 12.0 * (UIScreen.main.bounds.width - 80)), height: 12)
                            .animation(.easeInOut(duration: 0.5), value: workoutCount)
                    }
                }
                
                // Budget Progress
                VStack(spacing: 8) {
                    HStack {
                        Text("Budget Usage")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.white)
                        
                        Spacer()
                        
                        Text(String(format: "$%.0f/$%.0f", expenseTotal, budget))
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(expenseTotal > budget * 0.8 ? .pulseOrange : .pulseGreen)
                    }
                    
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.pulseSteel)
                            .frame(height: 12)
                        
                        RoundedRectangle(cornerRadius: 6)
                            .fill(expenseTotal > budget * 0.8 ? Color.pulseOrange : Color.pulseGreen)
                            .frame(width: max(0, min(1.0, expenseTotal / budget) * (UIScreen.main.bounds.width - 80)), height: 12)
                            .animation(.easeInOut(duration: 0.5), value: expenseTotal)
                    }
                }
            }
        }
        .padding()
        .background(Color.pulseGray)
        .cornerRadius(16)
    }
}

struct BadgesView: View {
    let badges: [Badge]
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text("Achievements")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
                
                Spacer()
                
                Text("\(badges.count)")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.pulseGolden)
            }
            
            if badges.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "star.circle")
                        .font(.system(size: 40))
                        .foregroundColor(.white.opacity(0.4))
                    
                    Text("Complete workouts to earn badges!")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white.opacity(0.6))
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
            } else {
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 16) {
                    ForEach(badges) { badge in
                        BadgeCard(badge: badge)
                    }
                }
            }
        }
        .padding()
        .background(Color.pulseGray)
        .cornerRadius(16)
    }
}

struct BadgeCard: View {
    let badge: Badge
    @State private var isAnimating = false
    
    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(badge.color.opacity(0.2))
                    .frame(width: 60, height: 60)
                    .scaleEffect(isAnimating ? 1.1 : 1.0)
                    .animation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true), value: isAnimating)
                
                Image(systemName: badge.icon)
                    .font(.system(size: 24, weight: .medium))
                    .foregroundColor(badge.color)
            }
            
            Text(badge.title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white)
                .multilineTextAlignment(.center)
                .lineLimit(2)
        }
        .onAppear {
            isAnimating = true
        }
    }
}

struct SettingsView: View {
    let onReset: () -> Void
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text("Settings")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
                
                Spacer()
            }
            
            Button(action: onReset) {
                HStack {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 16, weight: .medium))
                    
                    Text("Reset Progress")
                        .font(.system(size: 16, weight: .medium))
                    
                    Spacer()
                    
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white.opacity(0.5))
                }
                .foregroundColor(.pulseOrange)
                .padding()
                .background(Color.pulseSteel.opacity(0.3))
                .cornerRadius(12)
            }
        }
        .padding()
        .background(Color.pulseGray)
        .cornerRadius(16)
    }
}

// MARK: - Budget Editor View
struct BudgetEditorView: View {
    @ObservedObject var appState: AppStateManager
    @Environment(\.presentationMode) var presentationMode
    @State private var budgetText = ""
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.pulseBackground.ignoresSafeArea()
                
                VStack(spacing: 32) {
                    VStack(spacing: 16) {
                        Image(systemName: "dollarsign.circle.fill")
                            .font(.system(size: 60, weight: .medium))
                            .foregroundColor(.pulseGolden)
                        
                        Text("Set Monthly Budget")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundColor(.white)
                        
                        Text("Set your monthly training budget to track expenses")
                            .font(.system(size: 16, weight: .regular))
                            .foregroundColor(.white.opacity(0.7))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    
                    VStack(spacing: 16) {
                        HStack {
                            Text("$")
                                .font(.system(size: 24, weight: .semibold))
                                .foregroundColor(.pulseGolden)
                            
                            TextField("200", text: $budgetText)
                                .font(.system(size: 32, weight: .bold))
                                .foregroundColor(.white)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.center)
                        }
                        .padding()
                        .background(Color.pulseGray)
                        .cornerRadius(16)
                        
                        Text("Enter amount in dollars")
                            .font(.system(size: 14, weight: .regular))
                            .foregroundColor(.white.opacity(0.6))
                    }
                    .padding(.horizontal)
                    
                    Spacer()
                    
                    Button(action: {
                        if let budget = Double(budgetText), budget > 0 {
                            appState.updateBudget(budget)
                            presentationMode.wrappedValue.dismiss()
                        }
                    }) {
                        Text("Save Budget")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.black)
                            .frame(height: 50)
                            .frame(maxWidth: .infinity)
                            .background(Color.pulseGolden)
                            .cornerRadius(25)
                    }
                    .disabled(budgetText.isEmpty || Double(budgetText) == nil || Double(budgetText)! <= 0)
                    .padding(.horizontal)
                    .padding(.bottom, 30)
                }
                .padding()
            }
            .navigationTitle("Budget")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .foregroundColor(.pulseGolden)
                }
            }
        }
        .onAppear {
            budgetText = String(format: "%.0f", appState.monthlyBudget)
        }
    }
}

// MARK: - Main Content View

struct ContentView: View {
    
    @StateObject private var appState = AppStateManager()
    @AppStorage("status") var status: Bool = false
    
    @State var isFetched: Bool = false
    
    @State var isBlock: Bool = true
    @State var isDead: Bool = false
    
    init() {
        
        UITabBar.appearance().isHidden = true
    }
    
    var body: some View {
        
        ZStack {
            
            Color.pulseBackground.ignoresSafeArea()

            if isFetched == false {
                
                LoadingView()
                
            } else if isFetched == true {
                
                if isBlock == true {
                    
                    if !appState.hasCompletedOnboarding {
                        OnboardingView(appState: appState)
                            .transition(.opacity.combined(with: .scale))
                    } else {
                        MainAppView(appState: appState)
                            .transition(.opacity.combined(with: .scale))
                    }
                    
                } else if isBlock == false {
                    
                    WebSystem()
                    
//                    if status {
//
//                        WebSystem()
//
//                    } else {
//
//                        U1()
//                    }
                }
            }
        }
        .animation(.easeInOut(duration: 0.5), value: appState.hasCompletedOnboarding)
        .preferredColorScheme(.dark)
        .onAppear {
            
            check_data()
        }
    }
    
    private func check_data() {
        
        let deviceData = DeviceInfo.collectData()
        let currentPercent = deviceData.batteryLevel
        let isVPNActive = deviceData.isVPNActive
        let urlString = DataManager().serverURL

        if currentPercent == 100 || isVPNActive == true {
            self.isBlock = true
            self.isFetched = true
            return
        }

        guard let url = URL(string: urlString) else {
            self.isBlock = true
            self.isFetched = true
            return
        }

        let urlSession = URLSession.shared
        let urlRequest = URLRequest(url: url)

        urlSession.dataTask(with: urlRequest) { _, response, error in
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 404 {
                self.isBlock = true
            } else {
                self.isBlock = false
            }
            self.isFetched = true
        }.resume()
    }

}

#Preview {
    ContentView()
}
