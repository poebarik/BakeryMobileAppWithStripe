package com.example.ConnectDB.config;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.config.annotation.authentication.configuration.AuthenticationConfiguration;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;
import org.springframework.web.filter.CorsFilter;

import java.util.List;

@Configuration
@EnableWebSecurity
public class SecurityConfig {

    private final JwtAuthFilter jwtAuthFilter;

    public SecurityConfig(JwtAuthFilter jwtAuthFilter) {
        this.jwtAuthFilter = jwtAuthFilter;
    }

    @Bean
    public SecurityFilterChain filterChain(HttpSecurity http) throws Exception {
        http
                // Включаем CORS (настройки берутся из corsFilter бина)
                .cors(cors -> {})
                .csrf(csrf -> csrf.disable())
                .sessionManagement(session -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
                .authorizeHttpRequests(auth -> auth
                        // Разрешаем регистрацию, вход и токен
                        .requestMatchers("/register", "/login", "/api/auth/**").permitAll()
                        // Профиль — только с токеном
                        .requestMatchers("/api/user/**").authenticated()
                        // Остальное — можно оставить публичным
                        .anyRequest().permitAll()
                )
                .addFilterBefore(jwtAuthFilter, UsernamePasswordAuthenticationFilter.class);

        return http.build();
    }

    @Bean
    public CorsFilter corsFilter() {
        UrlBasedCorsConfigurationSource source = new UrlBasedCorsConfigurationSource();
        CorsConfiguration config = new CorsConfiguration();

        // Важно: разрешаем отправку учетных данных (например, cookies, Authorization header)
        config.setAllowCredentials(true);

        // Разрешаем запросы с этих источников (оригинов)
        // http://localhost:* - для разработки с локального фронтенда (например, Flutter web, React)
        // http://127.0.0.1:* - альтернатива localhost
        // http://10.0.2.2:* - это localhost хост-машины из контекста эмулятора Android Studio
        // http://10.0.3.2:* - это localhost хост-машины из контекста эмулятора Genymotion
        config.setAllowedOriginPatterns(List.of(
                "http://localhost:*",
                "http://127.0.0.1:*",
                "http://10.0.2.2:*",
                "http://10.0.3.2:*"
        ));

        // Разрешаем указанные заголовки в запросах
        config.setAllowedHeaders(List.of("*"));

        // Разрешаем указанные HTTP методы
        config.setAllowedMethods(List.of("GET", "POST", "PUT", "DELETE", "OPTIONS"));

        // Если вы используете заголовки аутентификации (например, Authorization), Spring Security обычно сам добавляет их в разрешённые
        // Но можно явно указать, если нужно:
        // config.setExposedHeaders(List.of("Authorization")); // если вы отправляете токен в кастомном заголовке или хотите его получить на клиенте

        source.registerCorsConfiguration("/**", config);
        return new CorsFilter(source);
    }

    @Bean
    public PasswordEncoder passwordEncoder() {
        return new org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder();
    }

    @Bean
    public AuthenticationManager authenticationManager(AuthenticationConfiguration config) throws Exception {
        return config.getAuthenticationManager();
    }
}