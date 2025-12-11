class ApiConfig {
  static const String newsApiKey = String.fromEnvironment('NEWS_API_KEY', defaultValue: 'f8ce6625bcd246e881731fcea05a7d0f');
  static const String baseUrl = 'https://newsapi.org/v2';
}