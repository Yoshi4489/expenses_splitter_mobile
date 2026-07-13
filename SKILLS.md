ABOUT APP
SplitShare is a mobile application built to help users track shared expenses, calculate who owes whom, and manage settlements. It appears to be heavily inspired by apps like Splitwise, focusing on a clean, modern user interface.

🛠️ Technical Skills & Architecture - SplitShare

This document highlights the technical proficiencies, architectural decisions, and tools utilized in the development of SplitShare, a modern expense-splitting and debt-simplification application.

📱 Frontend Development

Framework: Flutter (Dart)

UI/UX Design: Implemented a highly polished, responsive interface heavily utilizing Material 3 design principles.

Dynamic Theming: Engineered a robust, custom theme engine (AppThemes) that seamlessly toggles between intricate Light and Dark modes. Utilized dynamic color palettes and varied typography (Google Fonts: Plus Jakarta Sans, Work Sans, Hanken Grotesk).

Custom Widgets: Developed reusable, highly customizable UI components (e.g., CustomTextField, BalanceSummaryCard) to ensure DRY (Don't Repeat Yourself) code and visual consistency.

🏗️ Architecture & State Management

Design Pattern: Feature-First Architecture. The codebase is strictly organized by domain feature (Auth, Dashboard, Groups, Expenses) rather than by file type, ensuring high scalability and maintainability.

State Management: Riverpod. Used for reactive state management, caching, and dependency injection. Providers are strictly scoped to their respective feature folders to prevent core-folder bloat.

Routing: GoRouter (Planned/Integrated) for declarative, URL-based navigation and deep linking.

Separation of Concerns: Strict adherence to separating UI layers from business logic and database access layers (e.g., isolating DatabaseService and SupabaseConstants).

🗄️ Backend & Database (BaaS)

Backend Provider: Supabase (Backend-as-a-Service).

Database: PostgreSQL.

Relational Data Modeling: Designed a normalized SQL database schema accommodating complex entity relationships:

1-to-N relationships (Users to Expenses).

N-to-N relationships using Junction Tables (group_members bridging Users and Groups).

Data Integrity: Utilized PostgreSQL features like ON DELETE CASCADE, composite primary keys, and ENUM types to guarantee strict data integrity and prevent orphan records.

🔐 Security & Authentication

Authentication: Integrated Supabase Auth for secure user registration and login sessions.

Row Level Security (RLS): Implemented PostgreSQL Row Level Security policies to strictly control data access on a per-user and per-group basis, ensuring users can only read and modify data they are authorized to interact with.

Environment Security: Architecture designed to securely hide API keys and sensitive URLs using environment variables (.env).

🧮 Advanced Domain Logic (Core Features)

Debt Simplification Algorithms: (In Progress) Logic to calculate overlapping debts within groups and minimize the total number of transactions required to settle balances.

Unequal Expense Splitting: Architected the database and state to handle complex math for unequal shares, percentages, and exact-amount adjustments.