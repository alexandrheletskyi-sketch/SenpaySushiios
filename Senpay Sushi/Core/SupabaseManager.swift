import Foundation
import Supabase

enum SupabaseConfig {
    static let url = URL(string: "https://xlzhvxgnzxewawakkcvg.supabase.co")!
    static let anonKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Inhsemh2eGduenhld2F3YWtrY3ZnIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzM3ODIwODIsImV4cCI6MjA4OTM1ODA4Mn0.jaNlkGrkAZhwvZ8jweQNc_N4zI8Jc9BDcgg2J56QEGg"
}

final class SupabaseManager {
    static let shared = SupabaseClient(
        supabaseURL: SupabaseConfig.url,
        supabaseKey: SupabaseConfig.anonKey
    )
}
