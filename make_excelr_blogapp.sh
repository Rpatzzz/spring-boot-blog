#!/usr/bin/env bash
set -euo pipefail

APP=blog-app
rm -rf "$APP" "$APP.zip"
mkdir -p "$APP"/{src/main/java/com/example/blog/{config,controller,entity,repo,service,web},src/main/resources/templates,src/main/resources/static/css}

cat > "$APP/pom.xml" <<'XML'
<project xmlns="http://maven.apache.org/POM/4.0.0" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
  xsi:schemaLocation="http://maven.apache.org/POM/4.0.0 http://maven.apache.org/xsd/maven-4.0.0.xsd">
  <modelVersion>4.0.0</modelVersion>
  <groupId>com.example</groupId>
  <artifactId>blog-app</artifactId>
  <version>1.0.0</version>
  <properties>
    <java.version>17</java.version>
    <spring-boot.version>3.3.2</spring-boot.version>
  </properties>
  <dependencies>
    <dependency><groupId>org.springframework.boot</groupId><artifactId>spring-boot-starter-web</artifactId></dependency>
    <dependency><groupId>org.springframework.boot</groupId><artifactId>spring-boot-starter-thymeleaf</artifactId></dependency>
    <dependency><groupId>org.springframework.boot</groupId><artifactId>spring-boot-starter-data-jpa</artifactId></dependency>
    <dependency><groupId>org.springframework.boot</groupId><artifactId>spring-boot-starter-security</artifactId></dependency>
    <dependency><groupId>org.projectlombok</groupId><artifactId>lombok</artifactId><optional>true</optional></dependency>
    <dependency><groupId>com.h2database</groupId><artifactId>h2</artifactId><scope>runtime</scope></dependency>
    <dependency><groupId>org.thymeleaf.extras</groupId><artifactId>thymeleaf-extras-springsecurity6</artifactId><version>3.1.2.RELEASE</version></dependency>
    <dependency><groupId>org.springframework.boot</groupId><artifactId>spring-boot-starter-validation</artifactId></dependency>
    <dependency><groupId>org.springframework.boot</groupId><artifactId>spring-boot-starter-test</artifactId><scope>test</scope></dependency>
  </dependencies>
  <build>
    <plugins>
      <plugin><groupId>org.springframework.boot</groupId><artifactId>spring-boot-maven-plugin</artifactId></plugin>
    </plugins>
  </build>
</project>
XML
# Spring Security + Thymeleaf setup mirrors standard tutorials.[6][7]

cat > "$APP/src/main/resources/application.properties" <<'PROPS'
server.port=8080
spring.h2.console.enabled=true
spring.datasource.url=jdbc:h2:mem:blogdb;DB_CLOSE_DELAY=-1;MODE=MySQL
spring.datasource.username=sa
spring.datasource.password=
spring.jpa.hibernate.ddl-auto=create
spring.jpa.show-sql=true
spring.thymeleaf.cache=false
PROPS
# H2 for quick run; structure matches example guides for registration/login.[5]

cat > "$APP/src/main/java/com/example/blog/BlogApp.java" <<'JAVA'
package com.example.blog;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

@SpringBootApplication
public class BlogApp {
  public static void main(String[] args) {
    SpringApplication.run(BlogApp.class, args);
  }
}
JAVA
# Standard entry point.[6]

cat > "$APP/src/main/java/com/example/blog/entity/User.java" <<'JAVA'
package com.example.blog.entity;

import jakarta.persistence.*;
import lombok.Data;

import java.util.Set;

@Entity @Table(name="users") @Data
public class User {
  @Id @GeneratedValue(strategy=GenerationType.IDENTITY)
  private Long id;
  @Column(nullable=false) private String firstName;
  @Column(nullable=false) private String lastName;
  @Column(unique=true, nullable=false) private String email;
  @Column(nullable=false) private String password;
  @ManyToMany(fetch=FetchType.EAGER)
  @JoinTable(name="users_roles",
      joinColumns=@JoinColumn(name="user_id"),
      inverseJoinColumns=@JoinColumn(name="role_id"))
  private Set<Role> roles;
}
JAVA
# Typical user entity for registration/login.[5]

cat > "$APP/src/main/java/com/example/blog/entity/Role.java" <<'JAVA'
package com.example.blog.entity;

import jakarta.persistence.*;
import lombok.Data;

@Entity @Table(name="roles") @Data
public class Role {
  @Id @GeneratedValue(strategy=GenerationType.IDENTITY)
  private Long id;
  @Column(unique=true, nullable=false)
  private String name;
}
JAVA
# Role entity per common Spring Security setup.[5]

cat > "$APP/src/main/java/com/example/blog/entity/Post.java" <<'JAVA'
package com.example.blog.entity;

import jakarta.persistence.*;
import lombok.Data;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

@Entity @Table(name="posts") @Data
public class Post {
  @Id @GeneratedValue(strategy=GenerationType.IDENTITY)
  private Long id;
  private String title;
  @Column(length=500)
  private String shortDescription;
  @Lob
  private String content;
  private LocalDateTime createdAt = LocalDateTime.now();

  @ManyToOne(fetch = FetchType.LAZY)
  private User author;

  @OneToMany(mappedBy = "post", cascade = CascadeType.ALL, orphanRemoval = true)
  private List<Comment> comments = new ArrayList<>();
}
JAVA
# Blog post fields aligned with the dashboard and create-post UI.[5]

cat > "$APP/src/main/java/com/example/blog/entity/Comment.java" <<'JAVA'
package com.example.blog.entity;

import jakarta.persistence.*;
import lombok.Data;
import java.time.LocalDateTime;

@Entity @Table(name="comments") @Data
public class Comment {
  @Id @GeneratedValue(strategy=GenerationType.IDENTITY)
  private Long id;
  @Lob private String body;
  private LocalDateTime createdAt = LocalDateTime.now();

  @ManyToOne(fetch = FetchType.LAZY)
  private User author;

  @ManyToOne(fetch = FetchType.LAZY)
  private Post post;
}
JAVA
# Comment per post.[5]

cat > "$APP/src/main/java/com/example/blog/repo/UserRepository.java" <<'JAVA'
package com.example.blog.repo;

import com.example.blog.entity.User;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface UserRepository extends JpaRepository<User, Long> {
  Optional<User> findByEmail(String email);
}
JAVA

cat > "$APP/src/main/java/com/example/blog/repo/RoleRepository.java" <<'JAVA'
package com.example.blog.repo;

import com.example.blog.entity.Role;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface RoleRepository extends JpaRepository<Role, Long> {
  Optional<Role> findByName(String name);
}
JAVA

cat > "$APP/src/main/java/com/example/blog/repo/PostRepository.java" <<'JAVA'
package com.example.blog.repo;

import com.example.blog.entity.Post;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

import java.util.List;

public interface PostRepository extends JpaRepository<Post, Long> {
  @Query("select p from Post p where lower(p.title) like lower(concat('%', ?1, '%')) order by p.createdAt desc")
  List<Post> searchByTitle(String title);
}
JAVA

cat > "$APP/src/main/java/com/example/blog/repo/CommentRepository.java" <<'JAVA'
package com.example.blog.repo;

import com.example.blog.entity.Comment;
import com.example.blog.entity.Post;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface CommentRepository extends JpaRepository<Comment, Long> {
  List<Comment> findByPost(Post post);
}
JAVA

cat > "$APP/src/main/java/com/example/blog/service/UserService.java" <<'JAVA'
package com.example.blog.service;

import com.example.blog.entity.User;

public interface UserService {
  User register(String firstName, String lastName, String email, String rawPassword);
  User findByEmail(String email);
}
JAVA

cat > "$APP/src/main/java/com/example/blog/service/UserServiceImpl.java" <<'JAVA'
package com.example.blog.service;

import com.example.blog.entity.Role;
import com.example.blog.entity.User;
import com.example.blog.repo.RoleRepository;
import com.example.blog.repo.UserRepository;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

import java.util.Set;

@Service
public class UserServiceImpl implements UserService {
  private final UserRepository users;
  private final RoleRepository roles;
  private final PasswordEncoder encoder;

  public UserServiceImpl(UserRepository users, RoleRepository roles, PasswordEncoder encoder) {
    this.users = users; this.roles = roles; this.encoder = encoder;
  }

  @Override
  public User register(String firstName, String lastName, String email, String rawPassword) {
    User u = new User();
    u.setFirstName(firstName);
    u.setLastName(lastName);
    u.setEmail(email);
    u.setPassword(encoder.encode(rawPassword));
    Role role = roles.findByName("ROLE_USER").orElseGet(() -> {
      Role r = new Role(); r.setName("ROLE_USER"); return roles.save(r);
    });
    u.setRoles(Set.of(role));
    return users.save(u);
  }

  @Override
  public User findByEmail(String email) {
    return users.findByEmail(email).orElse(null);
  }
}
JAVA
# Registration with password hashing per standard patterns.[5][6]

cat > "$APP/src/main/java/com/example/blog/config/SecurityConfig.java" <<'JAVA'
package com.example.blog.config;

import com.example.blog.entity.User;
import com.example.blog.repo.UserRepository;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.core.userdetails.UsernameNotFoundException;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.web.SecurityFilterChain;

@Configuration
public class SecurityConfig {

  @Bean PasswordEncoder passwordEncoder(){ return new BCryptPasswordEncoder(); }

  @Bean
  UserDetailsService userDetailsService(UserRepository users){
    return username -> {
      User u = users.findByEmail(username).orElseThrow(() -> new UsernameNotFoundException("User not found"));
      UserDetails d = org.springframework.security.core.userdetails.User
        .withUsername(u.getEmail())
        .password(u.getPassword())
        .roles(u.getRoles().stream().map(r -> r.getName().replace("ROLE_","")).toArray(String[]::new))
        .build();
      return d;
    };
  }

  @Bean
  SecurityFilterChain web(HttpSecurity http) throws Exception {
    http
      .authorizeHttpRequests(auth -> auth
        .requestMatchers("/", "/register", "/login", "/css/**").permitAll()
        .anyRequest().authenticated())
      .formLogin(form -> form.loginPage("/login").defaultSuccessUrl("/dashboard", true).permitAll())
      .logout(logout -> logout.logoutUrl("/logout").logoutSuccessUrl("/login?logout").permitAll())
      .csrf(Customizer.withDefaults());
    return http.build();
  }
}
JAVA
# Security config follows the Spring guide for form login, custom login page, and secured dashboard.[6]

cat > "$APP/src/main/java/com/example/blog/controller/AuthController.java" <<'JAVA'
package com.example.blog.controller;

import com.example.blog.entity.User;
import com.example.blog.service.UserService;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

@Controller @Validated
public class AuthController {
  private final UserService users;
  public AuthController(UserService users){ this.users = users; }

  @GetMapping({"/","/login"}) public String login(){ return "login"; }

  @GetMapping("/register") public String registerPage(){ return "register"; }

  @PostMapping("/register")
  public String register(@RequestParam @NotBlank String firstName,
                         @RequestParam @NotBlank String lastName,
                         @RequestParam @Email String email,
                         @RequestParam @NotBlank String password,
                         Model model){
    if (users.findByEmail(email) != null){
      model.addAttribute("error","Email already registered");
      return "register";
    }
    users.register(firstName,lastName,email,password);
    return "redirect:/login?registered";
  }
}
JAVA
# Registration and login endpoints mimic typical tutorial flows.[5]

cat > "$APP/src/main/java/com/example/blog/controller/DashboardController.java" <<'JAVA'
package com.example.blog.controller;

import com.example.blog.entity.Comment;
import com.example.blog.entity.Post;
import com.example.blog.entity.User;
import com.example.blog.repo.CommentRepository;
import com.example.blog.repo.PostRepository;
import com.example.blog.repo.UserRepository;
import jakarta.validation.constraints.NotBlank;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@Controller
public class DashboardController {
  private final PostRepository posts;
  private final CommentRepository comments;
  private final UserRepository users;

  public DashboardController(PostRepository posts, CommentRepository comments, UserRepository users){
    this.posts = posts; this.comments = comments; this.users = users;
  }

  @GetMapping("/dashboard")
  public String dashboard(@RequestParam(value="q", required=false) String q, Model model){
    List<Post> list = (q == null || q.isBlank()) ? posts.findAll() : posts.searchByTitle(q);
    model.addAttribute("posts", list);
    model.addAttribute("q", q == null ? "" : q);
    return "dashboard";
  }

  @GetMapping("/posts/new")
  public String newPost(){ return "post_new"; }

  @PostMapping("/posts")
  public String createPost(@RequestParam @NotBlank String title,
                           @RequestParam String shortDescription,
                           @RequestParam String content,
                           @AuthenticationPrincipal UserDetails principal){
    User author = users.findByEmail(principal.getUsername()).orElseThrow();
    Post p = new Post();
    p.setTitle(title);
    p.setShortDescription(shortDescription);
    p.setContent(content);
    p.setAuthor(author);
    posts.save(p);
    return "redirect:/dashboard";
  }

  @GetMapping("/posts/{id}")
  public String viewPost(@PathVariable Long id, Model model){
    Post p = posts.findById(id).orElseThrow();
    model.addAttribute("post", p);
    model.addAttribute("comments", comments.findByPost(p));
    return "post_view";
  }

  @PostMapping("/posts/{id}/comments")
  public String addComment(@PathVariable Long id,
                           @RequestParam @NotBlank String body,
                           @AuthenticationPrincipal UserDetails principal){
    Post p = posts.findById(id).orElseThrow();
    User author = users.findByEmail(principal.getUsername()).orElseThrow();
    Comment c = new Comment();
    c.setBody(body);
    c.setAuthor(author);
    c.setPost(p);
    comments.save(c);
    return "redirect:/posts/"+id;
  }
}
JAVA
# Dashboard, create post, comment endpoints matching the screenshots.[5]

cat > "$APP/src/main/resources/templates/login.html" <<'HTML'
<!DOCTYPE html>
<html lang="en" xmlns:th="http://www.thymeleaf.org">
<head>
  <meta charset="UTF-8"><title>Login</title>
  <link rel="stylesheet" th:href="@{/css/app.css}">
</head>
<body>
<div class="card">
  <h2>Login</h2>
  <div th:if="${param.error}" class="alert">Invalid email or password</div>
  <div th:if="${param.logout}" class="alert">Logged out</div>
  <div th:if="${param.registered}" class="alert">Registration successful. Please login.</div>
  <form th:action="@{/login}" method="post">
    <label>Email:</label>
    <input type="text" name="username"/>
    <label>Password:</label>
    <input type="password" name="password"/>
    <button type="submit">Login</button>
  </form>
  <p>Don't have an account? <a th:href="@{/register}">Register here</a></p>
</div>
</body>
</html>
HTML
# Form login page per Spring Security docs.[6]

cat > "$APP/src/main/resources/templates/register.html" <<'HTML'
<!DOCTYPE html>
<html lang="en" xmlns:th="http://www.thymeleaf.org">
<head>
  <meta charset="UTF-8"><title>Registration</title>
  <link rel="stylesheet" th:href="@{/css/app.css}">
</head>
<body>
<div class="card">
  <h2>Registration</h2>
  <div th:if="${error}" class="alert" th:text="${error}"></div>
  <form th:action="@{/register}" method="post">
    <label>First Name:</label><input type="text" name="firstName"/>
    <label>Last Name:</label><input type="text" name="lastName"/>
    <label>Email:</label><input type="email" name="email"/>
    <label>Password:</label><input type="password" name="password"/>
    <button type="submit">Register</button>
  </form>
  <p>Already registered? <a th:href="@{/login}">Login</a></p>
</div>
</body>
</html>
HTML
# Registration form structure inspired by well-known tutorial.[5]

cat > "$APP/src/main/resources/templates/dashboard.html" <<'HTML'
<!DOCTYPE html>
<html lang="en" xmlns:th="http://www.thymeleaf.org" xmlns:sec="https://www.thymeleaf.org/thymeleaf-extras-springsecurity6">
<head>
  <meta charset="UTF-8"><title>Dashboard</title>
  <link rel="stylesheet" th:href="@{/css/app.css}">
</head>
<body>
<div class="nav">
  <div class="brand">Excelr Edtech Pvt Ltd</div>
  <a th:href="@{/dashboard}">Posts</a>
  <a th:href="@{/posts/new}">New Post</a>
  <form th:action="@{/logout}" method="post" style="display:inline;">
    <button type="submit">Logout</button>
  </form>
</div>

<div class="container">
  <h2>List of Blog Posts</h2>
  <form method="get" th:action="@{/dashboard}">
    <input type="text" name="q" placeholder="Search by title..." th:value="${q}"/>
    <button type="submit">Search</button>
  </form>
  <table>
    <thead>
    <tr><th>#</th><th>Post Title</th><th>Post Short Description</th><th>Post Created On</th><th>Actions</th></tr>
    </thead>
    <tbody>
    <tr th:each="p, iStat : ${posts}">
      <td th:text="${iStat.index + 1}">1</td>
      <td th:text="${p.title}">Title</td>
      <td th:text="${p.shortDescription}">Short</td>
      <td th:text="${#temporals.format(p.createdAt, 'yyyy-MM-dd HH:mm')}">date</td>
      <td><a th:href="@{'/posts/' + ${p.id}}">View</a></td>
    </tr>
    <tr th:if="${#lists.isEmpty(posts)}"><td colspan="5">No posts</td></tr>
    </tbody>
  </table>
</div>
</body>
</html>
HTML
# Dashboard table and search consistent with screenshot.[5]

cat > "$APP/src/main/resources/templates/post_new.html" <<'HTML'
<!DOCTYPE html>
<html lang="en" xmlns:th="http://www.thymeleaf.org">
<head>
  <meta charset="UTF-8"><title>Create Post</title>
  <link rel="stylesheet" th:href="@{/css/app.css}">
</head>
<body>
<div class="container">
  <h2>Create Post</h2>
  <form th:action="@{/posts}" method="post">
    <label>Title</label>
    <input type="text" name="title"/>
    <label>Short Description</label>
    <input type="text" name="shortDescription"/>
    <label>Content</label>
    <textarea name="content" rows="10" placeholder="Enter post content"></textarea>
    <button type="submit">Submit</button>
  </form>
  <p><a th:href="@{/dashboard}">Back to Dashboard</a></p>
</div>
</body>
</html>
HTML
# Create post page matching the screenshot flow.[5]

cat > "$APP/src/main/resources/templates/post_view.html" <<'HTML'
<!DOCTYPE html>
<html lang="en" xmlns:th="http://www.thymeleaf.org">
<head>
  <meta charset="UTF-8"><title>View Post</title>
  <link rel="stylesheet" th:href="@{/css/app.css}">
</head>
<body>
<div class="container">
  <h2 th:text="${post.title}">Title</h2>
  <p><i th:text="${#temporals.format(post.createdAt, 'yyyy-MM-dd HH:mm')}">date</i></p>
  <p th:text="${post.shortDescription}">short</p>
  <div th:utext="${post.content}">content</div>

  <h3>Comments</h3>
  <div th:each="c : ${comments}" class="comment">
    <p th:text="${c.body}">body</p>
  </div>

  <form th:action="@{'/posts/' + ${post.id} + '/comments'}" method="post">
    <textarea name="body" rows="3" placeholder="Write a comment"></textarea>
    <button type="submit">Add Comment</button>
  </form>

  <p><a th:href="@{/dashboard}">Back to Dashboard</a></p>
</div>
</body>
</html>
HTML
# Post view + add comment form.[5]

cat > "$APP/src/main/resources/static/css/app.css" <<'CSS'
body { font-family: Arial, sans-serif; background:#f7f7f7; }
.container { max-width: 900px; margin: 30px auto; background:#fff; padding:20px; border-radius:8px; }
.card { max-width: 420px; margin: 60px auto; background:#fff; padding: 20px; border-radius: 8px; }
label { display:block; margin-top:10px; }
input, textarea { width: 100%; padding:8px; margin-top:4px; }
button { margin-top:14px; padding:8px 14px; }
.alert { background:#e8f0fe; padding:8px; margin-bottom:10px; }
.nav { background:#222; color:#fff; padding:10px; display:flex; gap:12px; align-items:center; }
.nav a, .nav button { color:#fff; text-decoration:none; background:transparent; border:none; cursor:pointer; }
table { width:100%; border-collapse:collapse; margin-top:12px; }
th, td { border:1px solid #ddd; padding:8px; }
.brand { margin-right:auto; font-weight: bold; }
.comment { background:#fafafa; border:1px solid #eee; padding:8px; margin:8px 0; }
CSS

# Seed default user on first run
cat > "$APP/src/main/java/com/example/blog/web/DataSeeder.java" <<'JAVA'
package com.example.blog.web;

import com.example.blog.entity.Role;
import com.example.blog.entity.User;
import com.example.blog.repo.RoleRepository;
import com.example.blog.repo.UserRepository;
import org.springframework.boot.CommandLineRunner;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;

import java.util.Set;

@Component
public class DataSeeder implements CommandLineRunner {
  private final UserRepository users;
  private final RoleRepository roles;
  private final PasswordEncoder encoder;

  public DataSeeder(UserRepository users, RoleRepository roles, PasswordEncoder encoder) {
    this.users = users; this.roles = roles; this.encoder = encoder;
  }

  @Override public void run(String... args) {
    if (users.findByEmail("demo@example.com").isEmpty()) {
      Role role = roles.findByName("ROLE_USER").orElseGet(() -> {
        Role r = new Role(); r.setName("ROLE_USER"); return roles.save(r);
      });
      User u = new User();
      u.setFirstName("Demo"); u.setLastName("User"); u.setEmail("demo@example.com");
      u.setPassword(encoder.encode("password")); u.setRoles(Set.of(role));
      users.save(u);
    }
  }
}
JAVA

( cd "$APP" && zip -qr ../blog-app.zip . )
echo "Created blog-app and blog-app.zip"
