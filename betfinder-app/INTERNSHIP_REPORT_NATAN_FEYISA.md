# Internship Final Report

## Cover Page / Title Page

**Name of College:** American College of Technology  
**Department / Program:** Computer Science  
**Student Name:** Natan Feyisa  
**Student ID:** 008/BCS-B6/2024  
**Company Name:** [Company Name]  
**Internship Department / Unit:** [Backend Development / Software Development Department]  
**Internship Supervisor:** [Supervisor Name]  
**Report Submission Date:** September 21, 2026  

---

## Acknowledgement

I would like to express my sincere gratitude to [Company Name] for giving me the opportunity to complete my internship and gain practical experience in software development. I am especially thankful to [Supervisor Name] and the development team for their guidance, technical support, and willingness to share their professional experience throughout the internship period.

I would also like to thank American College of Technology and the Department of Computer Science for preparing me with the theoretical foundation required to participate in a real software development environment. The knowledge I gained from my courses helped me understand and contribute to backend development tasks more effectively.

Finally, I am grateful to everyone who supported me directly or indirectly during the internship and during the preparation of this report.

---

## Executive Summary

This internship report summarizes my practical experience as a Computer Science intern, mainly focusing on backend development using Node.js. During the internship, I worked on a real estate rental and property listing project called **BetFinder / ቤትFinder**, a platform designed to help users find verified homes, apartments, villas, land, offices, and rental properties around them.

The project included mobile and web interfaces built with Flutter, while the backend side focused on API design, authentication, database interaction, property listing management, user profile handling, location-based features, and deployment preparation. The backend concepts used in the project included Node.js, REST API design, authentication flow, Supabase integration, PostgreSQL-style data modeling, environment variables, validation, cloud deployment, and client-server communication.

Through this internship, I improved my understanding of how backend systems support user-facing applications. I also gained practical experience in debugging, testing API behavior, securing configuration data, integrating frontend and backend workflows, and preparing an application for deployment. The internship helped me connect classroom knowledge with real development practices and strengthened my interest in backend engineering and full-stack software development.

---

## Table of Contents

1. Acknowledgement  
2. Executive Summary  
3. List of Acronyms  
4. Introduction  
5. Objectives of the Internship  
6. Specific Job Information / Job Description  
7. Accomplishments  
8. Reflection and Evaluation  
9. Conclusion  
10. Recommendations  
11. References / Bibliography  

---

## List of Acronyms

**API** - Application Programming Interface  
**CRUD** - Create, Read, Update, Delete  
**DB** - Database  
**HTTP** - Hypertext Transfer Protocol  
**JSON** - JavaScript Object Notation  
**JWT** - JSON Web Token  
**NPM** - Node Package Manager  
**REST** - Representational State Transfer  
**SQL** - Structured Query Language  
**UI** - User Interface  
**UX** - User Experience  
**URL** - Uniform Resource Locator  

---

# 1. Introduction

## 1.1 Background of the Organization

[Company Name] is a [brief description of the company, such as software development company, technology company, real estate technology company, or IT service provider]. The organization works on [main services or products of the company], and provides practical exposure to software development, project planning, backend systems, frontend development, deployment, and teamwork.

During my internship, I was assigned to work with the software development team, mainly focusing on backend development tasks related to a property listing platform. The internship gave me an opportunity to observe how software projects are planned, developed, tested, improved, and prepared for deployment in a real environment.

## 1.2 General Overview of the Internship

The internship focused on the development of **BetFinder / ቤትFinder**, a real estate listing and rental platform. The goal of the project is to help users search for homes and properties based on location, price, property type, owner or seller information, and availability. The application supports user registration, profile management, property posting, property search, favorites, location selection, and responsive web/mobile presentation.

My main focus was the backend side of the system using Node.js concepts and backend development practices. I worked on understanding how the backend communicates with the Flutter application, how data is structured, how authentication is handled, and how property-related information is stored and retrieved. I also participated in improving the application flow, location handling, user profile data, and deployment readiness.

---

# 2. Objectives of the Internship

The main objective of the internship was to gain practical experience in software development and apply computer science knowledge in a real project environment.

The specific objectives were:

1. To understand how backend systems are designed and integrated with mobile and web applications.
2. To gain practical experience with Node.js backend development concepts.
3. To learn how REST APIs are structured for authentication, user profiles, property listings, and search features.
4. To understand database design for real estate listing platforms.
5. To work with environment variables and secure configuration management.
6. To learn how frontend applications communicate with backend services.
7. To improve debugging, testing, and problem-solving skills.
8. To gain experience with Git, GitHub, deployment workflows, and version control.
9. To improve teamwork, documentation, and professional communication skills.
10. To understand the complete software development lifecycle from development to deployment.

---

# 3. Specific Job Information / Job Description

## 3.1 Intern Role

My role during the internship was related to backend and full-stack development support. I mainly focused on the backend logic and integration requirements for the BetFinder platform. My responsibilities included understanding the project requirements, designing backend data flows, supporting authentication and profile management, preparing data structures, and assisting the connection between the backend and the Flutter-based client application.

## 3.2 Main Responsibilities

My main responsibilities included:

1. Studying the project requirements and identifying backend features needed by the application.
2. Supporting backend architecture planning using Node.js and REST API principles.
3. Designing API flow for user authentication, registration, login, password reset, profile completion, and property management.
4. Working with user data such as name, father's name, phone number, email, and account role.
5. Supporting property listing data structures including title, description, price, property type, listing purpose, owner/seller name, location, bedrooms, bathrooms, area, and verification status.
6. Improving location-related data flow so that property posts can include region, city, subcity, and local area details.
7. Supporting search behavior so users can search by property title, location, seller name, owner name, price, and property category.
8. Working with Supabase concepts for authentication, database storage, and environment configuration.
9. Managing configuration values through environment files and deployment environment variables.
10. Using Git and GitHub for version control and project publishing.
11. Preparing the application for web deployment using Vercel.
12. Debugging issues related to frontend-backend communication, missing assets, routing, environment variables, and deployment settings.

## 3.3 Skills and Knowledge Gained

During the internship, I gained and improved the following technical skills:

**Node.js Backend Development:** I improved my understanding of how Node.js can be used to build scalable backend services, handle requests, organize routes, manage controllers, and connect with databases or external services.

**REST API Design:** I learned how client applications communicate with backend services using endpoints. I understood how HTTP methods such as GET, POST, PUT, PATCH, and DELETE are used to perform CRUD operations.

**Authentication and Authorization:** I studied authentication flows such as sign up, sign in, password reset, session handling, and token-based authentication using JWT-style concepts. I also learned the importance of protecting user data and controlling access to private information.

**Database and Data Modeling:** I gained practical understanding of how user profiles, property listings, favorites, locations, and roles can be modeled in a database. I learned the importance of choosing clear field names, validation rules, and relationships between data entities.

**Supabase Integration:** I worked with Supabase-related concepts such as project URL, anon key, authentication redirect URLs, and environment variables. This helped me understand backend-as-a-service platforms and how they can support application development.

**Environment Configuration:** I learned how sensitive values such as API URLs and keys should be managed using environment variables rather than hardcoding them directly in the application.

**Git and GitHub:** I practiced version control activities such as checking status, staging files, committing changes, pushing to GitHub, and keeping the repository updated.

**Deployment Concepts:** I learned how a web version of the application can be deployed using Vercel, including root directory configuration, build commands, environment variables, and production deployment.

**Debugging and Testing:** I improved my ability to read error messages, identify causes, and fix issues such as missing assets, invalid configuration, analyzer warnings, and deployment errors.

**Professional Skills:** I improved communication, documentation, task planning, and the ability to explain technical decisions clearly.

## 3.4 Computer Science Principles Applied

Several computer science principles and practices were applied during the internship:

1. **Software Engineering:** Requirements analysis, modular design, version control, documentation, testing, and deployment.
2. **Database Systems:** Data modeling, entity relationships, query planning, and structured storage.
3. **Web Programming:** HTTP communication, REST APIs, client-server architecture, and JSON data exchange.
4. **Security:** Authentication, authorization, password reset flow, environment variables, and protection of sensitive configuration.
5. **Human-Computer Interaction:** Improving user flow, form design, responsive layouts, and user experience.
6. **Problem Solving:** Debugging build errors, analyzing logs, tracing issues, and applying suitable fixes.

---

# 4. Accomplishments

During the internship, I contributed to several parts of the BetFinder project. The major accomplishments are listed below.

## 4.1 Backend Structure and API Planning

I participated in planning the backend structure for features such as authentication, profile management, property listings, favorites, search, location handling, and owner/seller information. This helped define what data the frontend needed from the backend and how the backend should respond.

## 4.2 User Registration and Profile Flow

The registration and profile flow was improved so that users can provide important information such as name, father's name, phone number, and email. The father's name field was planned as optional. This reduced the need for multiple separate pages and made the onboarding process more direct.

## 4.3 Property Posting Data Requirements

For seller and landlord users, property posting requirements were improved by adding clearer location information. A property post should include the region, city, subcity, and specific local area when available. For example, if a property is in Addis Ababa, the seller should be able to specify the area inside Addis Ababa. If the property is in Oromia or another region, the seller should also provide the more specific location.

## 4.4 Search Improvement

The search requirement was improved so clients can search not only by property title or location, but also by seller name or owner name. This feature is useful when customers know a trusted landlord, property owner, or seller and want to find listings connected to that person.

## 4.5 Authentication and Supabase Configuration

I worked with Supabase configuration, including project URL, anon key, redirect URLs, and environment variables. I learned how wrong environment variable names or values can cause deployment and authentication issues.

## 4.6 Web Deployment Preparation

The project was prepared for web deployment using Vercel. This included configuring the root directory, build settings, environment variables, and project name. I also learned how Vercel creates deployment URLs and how GitHub pushes can trigger new deployments.

## 4.7 UI and UX Integration Support

Although my main focus was backend, I also supported frontend integration because backend features must match the user interface. I helped align the mobile and web experience, including the splash screen, profile page, search page, property cards, bottom navigation, and responsive layout.

## 4.8 Error Fixing and Debugging

Several problems were identified and solved during development, including:

1. Missing asset errors during Android release build.
2. Invalid environment variable configuration on Vercel.
3. Splash screen and branding inconsistencies.
4. Search and profile UI improvements.
5. Analyzer warnings caused by unused code and missing `const` constructors.
6. Deployment naming and domain confusion.
7. Web loading background and navigation style issues.

These tasks improved the quality and readiness of the application.

---

# 5. Reflection and Evaluation

## 5.1 How the Internship Fits My Career Goals

This internship fits my career goals because I want to become a skilled software developer with strong backend and full-stack development ability. Working on BetFinder helped me understand how backend services support real applications and how important backend design is for performance, security, and user experience.

The internship also helped me see the relationship between backend logic, database structure, frontend interfaces, and deployment platforms. This experience is directly connected to my goal of building practical software solutions that solve real problems.

## 5.2 Change in Career Goals

Before the internship, I was interested in general software development. After working on the project, my interest in backend development became stronger. I learned that backend engineering involves more than writing APIs. It includes database planning, authentication, security, deployment, error handling, documentation, and communication with frontend developers.

As a result, I became more interested in improving my Node.js, database, API security, and cloud deployment skills.

## 5.3 Value of the Internship

The internship was valuable because it connected theory with practice. In class, I studied concepts such as databases, web programming, programming logic, and software engineering. During the internship, I applied those concepts to a real project with real requirements.

The project also taught me that software development requires continuous testing, feedback, and improvement. Small details such as environment variables, asset paths, redirect URLs, and route handling can affect whether an application works correctly.

## 5.4 Challenges Faced During the Internship

Some of the challenges I faced during the internship were:

1. Understanding how backend configuration affects both web and mobile applications.
2. Handling environment variables correctly for local development and deployment.
3. Debugging errors from Flutter, Supabase, Android build tools, and Vercel.
4. Making sure backend data requirements matched frontend forms and screens.
5. Understanding authentication redirects and password reset configuration.
6. Balancing UI/UX requirements with backend data flow.
7. Learning how to prepare a project for both mobile and web platforms.

These challenges helped me improve my patience, debugging process, and technical decision-making.

## 5.5 Strengths

My strengths during the internship included:

1. Willingness to learn new tools and technologies.
2. Ability to follow error messages and search for the source of problems.
3. Interest in backend logic, database structure, and API behavior.
4. Attention to user flow and practical application requirements.
5. Ability to work step by step and improve the project through feedback.

## 5.6 Areas for Improvement

The internship also showed me areas where I need to improve:

1. I need to strengthen my advanced Node.js and Express.js knowledge.
2. I need more practice with writing automated backend tests.
3. I need to improve my understanding of production security practices.
4. I need to gain deeper knowledge of database optimization and indexing.
5. I need to improve documentation habits during development.
6. I need to practice deployment workflows more frequently.

---

# 6. Conclusion

The internship was an important learning experience that helped me understand real software development practices. My main focus was backend development using Node.js concepts, API design, authentication, data modeling, environment configuration, and integration with a Flutter-based mobile and web application.

Through the BetFinder / ቤትFinder project, I learned how backend systems support property listing platforms by managing users, profiles, locations, property data, search behavior, and deployment configuration. I also learned how to solve practical problems that appear during development, testing, and deployment.

Overall, the internship improved my technical knowledge, professional confidence, and understanding of the software development lifecycle. It also strengthened my interest in backend development and full-stack application development.

---

# 7. Recommendations

## 7.1 Recommendations for Future Computer Science Interns

Future interns should prepare themselves before starting an internship by reviewing programming fundamentals, database concepts, web development, Git, and basic backend development. For students interested in backend development, I recommend learning Node.js, Express.js, REST APIs, SQL databases, authentication, and environment variable management.

Interns should also practice reading documentation and error messages. Many real development problems are solved by carefully understanding the error, identifying the source, and testing possible solutions step by step.

## 7.2 Tips for Finding and Preparing for an Internship

1. Build small projects before applying for internships.
2. Learn Git and GitHub because most companies use version control.
3. Practice backend API development using Node.js and Express.js.
4. Learn database basics and how to design simple data models.
5. Prepare a portfolio or GitHub repository to show your work.
6. Be ready to learn from feedback and ask questions respectfully.
7. Study deployment basics such as environment variables, hosting, and build commands.

## 7.3 Tips for Making the Most of an Internship

1. Keep notes of tasks, errors, solutions, and lessons learned.
2. Communicate clearly with supervisors and team members.
3. Ask for clarification when requirements are not clear.
4. Test changes before submitting or pushing them.
5. Learn from both backend and frontend tasks, even if your main focus is one area.
6. Try to understand the full system, not only the task assigned to you.

## 7.4 Personal Comments About the Company and Internship

[Write your personal comments about the company, the work environment, your supervisor, the team, and what you liked or disliked about the internship.]

## 7.5 Recommendation for Future Student Placement

[Write whether you recommend this company for future interns or not. Explain your reason based on supervision, learning opportunity, work environment, project quality, and professional support.]

## 7.6 Recommendations for Improving the Internship Program

[Write recommendations such as better onboarding, clearer task assignment, more mentoring sessions, access to documentation, regular feedback meetings, or more structured training.]

---

# 8. References / Bibliography

1. Node.js Documentation. https://nodejs.org/en/docs  
2. Express.js Documentation. https://expressjs.com  
3. Supabase Documentation. https://supabase.com/docs  
4. Flutter Documentation. https://docs.flutter.dev  
5. Vercel Documentation. https://vercel.com/docs  
6. Git Documentation. https://git-scm.com/doc  
7. PostgreSQL Documentation. https://www.postgresql.org/docs  

---

# Formatting Note

When converting this report to Microsoft Word or PDF, use the required format from the template:

1. Font: Times New Roman
2. Font size: 12
3. Line spacing: 1.5
4. Alignment: Justified
5. Chapter headings: 16 pt, bold
6. Subheadings: 14 pt, bold
7. Cover page can use separate formatting as needed
