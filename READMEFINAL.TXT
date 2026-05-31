UNIDEL REAL-TIME STUDENT SPORTS TRACKING SYSTEM
DETAILED PROJECT WRITE-UP (CHAPTERS THREE TO FIVE)

====================================================================
CHAPTER THREE: METHODOLOGY/SYSTEM ANALYSIS AND DESIGN
====================================================================

3.1 Introduction to system analysis
System analysis for this project focuses on identifying the operational, technical, and institutional needs for tracking student physical activities in real time. The problem domain includes athlete movement monitoring, vital trend awareness, geofence control, and timely intervention by administrators. The analysis showed that the system must support:
- Continuous telemetry capture from user devices.
- Reliable storage under unstable connectivity.
- Real-time monitoring for sports supervisors.
- Risk-focused indicators for quick decision making.

The analysis also established that a single-interface solution is not enough. A complete solution requires coordinated modules:
- Mobile-side tracking for data acquisition.
- Backend processing for validation and analytics.
- Admin dashboard for live oversight.
- Database services for persistence and reporting.

[PHOTO PROMPT - PLACE AFTER 3.1]
Insert Figure 3.1: Problem Context Diagram.
Required photo type: Conceptual system problem map (manual design or generated diagram) showing athletes, mobile app, backend server, admin map, and database.
Suggested AI prompt: "Create an academic system context diagram for a real-time sports tracking platform in a university environment, showing athletes with phones, GPS telemetry flow to backend, admin monitoring dashboard, and database storage, clean blue technology style."


3.2 Research methodology (Where applicable)
The project adopted an applied software engineering methodology using iterative prototyping and integration testing. This methodology was selected because the system combines real-time data flow, cross-platform frontend behavior, and backend event processing.

Methodology phases used:
- Requirement elicitation from the sports tracking use case.
- Early prototype for session lifecycle and telemetry ingestion.
- Iterative refinement of frontend, backend, and visualization modules.
- Repeated test cycles using simulated and real-time payload streams.
- Validation of metrics, synchronization, and alert behavior.

Research style:
- Design-and-build method for implementation outcomes.
- Experimental validation through endpoint tests and live dashboard feedback.
- Comparative checks between expected and observed runtime behavior.

[PHOTO PROMPT - PLACE AFTER 3.2]
Insert Figure 3.2: Development Methodology Flow.
Required photo type: Flowchart of iterative process (Requirements -> Design -> Build -> Test -> Refine -> Deploy).
Suggested AI prompt: "Design a professional software development lifecycle flowchart for an academic real-time tracking system using iterative prototyping, with arrows, minimal labels, and clean modern style."


3.3 Description of the existing system
Before the proposed system, student activity monitoring is commonly fragmented. Existing practice may rely on manual attendance records, isolated fitness apps, or delayed reports with no unified campus control panel.

Limitations observed in existing approaches:
- No dedicated geofence enforcement for sports zones.
- Poor real-time visibility for coaches or administrators.
- Limited offline support during network interruptions.
- Weak session-based analytics and event traceability.
- No integrated emergency-oriented monitoring workflow.

In institutional settings, these gaps increase response delay and reduce reliability of data-driven decisions.

[PHOTO PROMPT - PLACE AFTER 3.3]
Insert Figure 3.3: Existing Process Snapshot.
Required photo type: Before-state illustration (manual logbook, scattered devices, delayed communication).
Suggested AI prompt: "Create an illustration showing a fragmented sports monitoring process in a university: manual records, disconnected apps, and delayed supervision, semi-realistic educational style."


3.4 The Proposed System
The proposed system is a unified real-time platform for tracking student sports activity, assessing movement/vitals patterns, and exposing live operational metrics through an administrative dashboard.

High-level process:
1. User starts a session from the tracking interface.
2. Device telemetry is captured continuously.
3. Data is cached locally when offline.
4. Unsynced records are forwarded to backend API.
5. Backend validates and stores telemetry.
6. Aggregated metrics are computed per session.
7. Live updates are emitted to monitoring interfaces.
8. Admin dashboard displays status, trends, and alerts.

Core characteristics:
- Offline-first data strategy.
- Real-time monitoring and event streams.
- Geofence-aware validation logic.
- Structured session history for evaluation.
- Lightweight deployment model for institutional use.

[PHOTO PROMPT - PLACE AFTER 3.4]
Insert Figure 3.4: Proposed System Workflow.
Required photo type: End-to-end process diagram from athlete device to admin map.
Suggested AI prompt: "Generate a clean end-to-end workflow diagram for a real-time sports tracking system: mobile telemetry capture, API processing, database storage, live dashboard output, and risk alerting."


3.5 Significance and Challenges of the proposed system
Significance:
- Improves institutional visibility of sports sessions in real time.
- Enables evidence-based performance and safety decisions.
- Supports continuity through offline capture and deferred sync.
- Builds reliable session archives for reporting and supervision.
- Creates a scalable base for future wearable integration.

Challenges:
- GPS noise and location drift may affect precision.
- Connectivity instability can delay synchronization.
- Production hardening needed for security, scaling, and resilience.
- Field behavior may vary across devices and environments.
- Long-term data growth requires retention and indexing strategy.

[PHOTO PROMPT - PLACE AFTER 3.5]
Insert Figure 3.5: Benefits vs Challenges Matrix.
Required photo type: Two-column infographic (left benefits, right challenges).
Suggested AI prompt: "Create a professional infographic comparing significance and challenges of a university real-time sports tracking system, blue futuristic theme, clean typography."


3.6 Data Collection
Data collection is event-driven and session-centric. The system gathers raw telemetry and metadata, then derives analytical indicators.

Data categories:
- Identity/session: user_id, device_id, session_id, timestamps, state.
- Telemetry: latitude, longitude, speed, accuracy, altitude, bearing, time.
- Optional wearable-like fields: heart rate, cadence, body temperature.
- Derived values: distance, pace trends, load indicators, risk scores.
- Operational markers: sync status, latency, signal state.

Collection channels:
- Mobile collection and local persistence.
- API batch/stream submission.
- Backend validation and commit.
- Real-time publish for admin views.

[PHOTO PROMPT - PLACE AFTER 3.6]
Insert Figure 3.6: Data Collection Pipeline.
Required photo type: Pipeline diagram with data fields and direction arrows.
Suggested AI prompt: "Design a data pipeline diagram for sports telemetry collection including device sensors, local cache, backend API, database, and dashboard analytics."


3.7 Data set Collection (if applicable)
No external public machine-learning dataset is mandatory for the core implementation. The system mainly uses internally generated and operational data.

Dataset sources used:
- Runtime telemetry generated by active sessions.
- Simulated movement data for controlled testing.
- Historical session tables for retrospective analysis.

Where extended study is required, future dataset collection can include:
- Multi-day athlete traces across sports categories.
- Tagged event labels (normal, warning, critical).
- Environmental context (weather, field condition, schedule).

[PHOTO PROMPT - PLACE AFTER 3.7]
Insert Figure 3.7: Sample Dataset Table.
Required photo type: Screenshot of anonymized telemetry table or generated mock CSV preview.
Suggested AI prompt: "Create an academic-style table preview of sports telemetry dataset with columns: session_id, timestamp, latitude, longitude, speed, heart_rate, cadence, risk_score."


3.8 System Design (Structural Design, Database Design and Specification, Interface Design)
Structural Design:
The system follows a modular design with clear separation of concerns:
- Presentation layer: landing, dashboard, and admin map interfaces.
- Application layer: session control, telemetry handlers, metric processors.
- Data layer: local and backend relational storage.
- Real-time layer: event transport for live updates.

Database Design and Specification:
The design supports session-driven normalization:
- User table for participant identity.
- Session table for start/end state and metadata.
- Telemetry table for coordinate and sensor records.
- Optional logs/queue tables for synchronization and diagnostics.

Design principles:
- Primary and foreign keys enforce relationships.
- Timestamp indexing improves timeline queries.
- Session-centric retrieval simplifies reporting.
- Migration-ready structure supports expansion.

Interface Design:
- Athlete-side interface: simple controls (start, pause, stop), live status.
- Admin interface: map visibility, tracked athletes, metrics, protocol feed.
- Presentation interface: concise sections for demonstration and evaluation.

[PHOTO PROMPT - PLACE AFTER 3.8]
Insert Figure 3.8A: Structural Module Diagram.
Required photo type: Block diagram showing frontend, backend, database, websocket/event channel.
Suggested AI prompt: "Draw a clean software module diagram for a real-time sports tracking platform with frontend app, backend API, socket layer, and database."

Insert Figure 3.8B: Database ER Diagram.
Required photo type: ERD showing User, Session, Telemetry, SyncQueue relationships.
Suggested AI prompt: "Generate an entity-relationship diagram for a sports tracking database with users, sessions, telemetry, and synchronization queue entities."

Insert Figure 3.8C: Interface Mockup Board.
Required photo type: Collage/screenshot of landing page, live dashboard, and admin map.
Suggested AI prompt: "Create a UI board showing three screens of a university sports tracker: futuristic landing page, live metrics dashboard, and admin map interface."


3.9 Design methodology (Materials and Method)
Materials:
- Development workstation (Windows-based environment).
- Backend runtime and package dependencies.
- Frontend Flutter SDK and related libraries.
- Database engines for local and relational persistence.
- Browser and API test clients for validation.

Method:
- Model key entities and interaction flows.
- Implement backend endpoints and real-time handlers.
- Implement frontend session controls and telemetry logic.
- Integrate persistence and synchronization workflow.
- Run iterative functional and integration tests.

[PHOTO PROMPT - PLACE AFTER 3.9]
Insert Figure 3.9: Materials and Method Grid.
Required photo type: Table/infographic listing tools and roles in implementation.
Suggested AI prompt: "Create an academic materials-and-method infographic for software project implementation, with tools, purpose, and workflow steps in clean blue style."


3.10 System architecture
The architecture is a hybrid client-server model with real-time messaging support.

Architecture layers:
- Client layer (tracking input and user controls).
- API layer (validation, business logic, control endpoints).
- Event layer (live broadcast to admin interfaces).
- Data layer (relational persistence and query support).

Data movement:
- Upstream: device telemetry to backend.
- Internal: backend processing to storage.
- Downstream: metric/event broadcast to dashboards.

[PHOTO PROMPT - PLACE AFTER 3.10]
Insert Figure 3.10: System Architecture Diagram.
Required photo type: Layered architecture diagram with directional arrows.
Suggested AI prompt: "Design a layered system architecture diagram for real-time sports tracking with client layer, API layer, event layer, and database layer, futuristic educational style."


3.11 System UML implementation
UML artifacts for this project include:
- Use Case Diagram: athlete and admin interactions.
- Activity Diagram: session start to stop lifecycle.
- Sequence Diagram: telemetry submission and processing cycle.
- Class Diagram: core data and service classes.

Purpose of UML:
- Clarifies interactions before implementation.
- Improves maintainability and documentation quality.
- Supports academic traceability from design to code.

[PHOTO PROMPT - PLACE AFTER 3.11]
Insert Figure 3.11A: Use Case Diagram.
Insert Figure 3.11B: Sequence Diagram.
Insert Figure 3.11C: Activity Diagram.
Required photo type: UML diagrams from draw.io, Visio, Lucidchart, or PlantUML exports.
Suggested AI prompt: "Generate UML diagrams for a real-time sports tracking system: use case, sequence, and activity with actors athlete and admin, and components mobile app, backend API, and dashboard."


3.12 Performance Evaluation Metrics (if applicable)
Performance evaluation should measure system correctness, responsiveness, and reliability.

Applicable metrics:
- Telemetry ingestion success rate.
- Average API response latency.
- Synchronization success percentage.
- Geofence compliance ratio.
- Event propagation delay to dashboard.
- Session completion integrity (start/pause/resume/stop consistency).

Optional extended metrics:
- Throughput under concurrent sessions.
- Error recovery time after network interruption.
- Data consistency after offline resynchronization.

[PHOTO PROMPT - PLACE AFTER 3.12]
Insert Figure 3.12: Performance Dashboard Snapshot.
Required photo type: Screenshot/chart of live metrics panel and trend graph.
Suggested AI prompt: "Create a realistic analytics dashboard image showing latency, sync success, geofence compliance, and telemetry throughput for a real-time sports tracking system."


====================================================================
CHAPTER FOUR: SYSTEM IMPLEMENTATION AND TESTING
====================================================================

4.1 Introduction
This chapter explains how the proposed design was transformed into a working system. It presents the implementation environment, programming decisions, requirement realization, deployment process, and validation outcomes.

[PHOTO PROMPT - PLACE AFTER 4.1]
Insert Figure 4.1: Implementation Environment Overview.
Required photo type: Screenshot collage of IDE, terminal, running app, and browser dashboard.


4.2 Language Implementation
Implementation combines frontend and backend technologies:
- Frontend implementation handles session control, interface rendering, and local persistence.
- Backend implementation handles API endpoints, validation logic, event emission, and centralized storage.

The integrated workflow allows data to move from user input to live admin output with traceable processing states.


4.3 Choice of Programming Language
Chosen stack:
- Dart (Flutter) for multi-platform client and interface consistency.
- Python for backend services, API design, and rapid integration.
- SQL for relational data management.
- JavaScript/CSS/HTML for administrative web views.


4.4 Language justification
Justification:
- Dart/Flutter supports fast UI iteration and cross-platform execution.
- Python accelerates backend development with rich ecosystem support.
- SQL provides structured, reliable data relationships and querying.
- JavaScript enables responsive, dynamic web dashboard behavior.

This combination balances development speed, maintainability, and academic demonstrability.


4.5 Requirement Specification (Functional and Non functional Requirements)
Functional Requirements:
- User can start, pause, resume, and stop activity sessions.
- System can capture and store telemetry points.
- Backend can process and validate incoming records.
- Admin can view live session and metric updates.
- System can generate session-level analytical outputs.

Non-Functional Requirements:
- Reliability under temporary network failure.
- Acceptable latency for live dashboard updates.
- Usable interfaces for both athlete and administrator roles.
- Data integrity and consistency across sync operations.
- Expandable architecture for future features.


4.6 System Implementation and Deployment
Implementation steps:
- Configure backend environment and dependencies.
- Initialize database schema and required tables.
- Run backend API and event services.
- Launch frontend interface for telemetry generation.
- Validate end-to-end flow with live session execution.

Deployment profile:
- Development deployment through local host and script-based startup.
- Container-ready artifacts can be used for controlled server deployment.

[PHOTO PROMPT - PLACE AFTER 4.6]
Insert Figure 4.6: Deployment Topology.
Required photo type: Diagram showing local/frontend/backend/database deployment path.
Suggested AI prompt: "Create a deployment diagram for a university sports tracker showing frontend client, Flask backend, database, and admin browser access on local network."


4.7 System requirement
Hardware Requirements (minimum):
- Multi-core processor machine.
- 4GB RAM or higher.
- Stable internet for synchronization tests.
- GPS-capable device for real field testing.

Software Requirements:
- Supported operating system (Windows/Linux/macOS for development).
- Runtime environments and package managers for frontend/backend.
- Browser for admin interface usage.
- Database runtime for persistence.


4.8 System Evaluation
Evaluation confirms whether project objectives were achieved:
- Session lifecycle control behaves as expected.
- Telemetry data appears in live monitoring views.
- Aggregated metrics update correctly.
- Offline-first behavior supports deferred synchronization.
- Admin dashboard reflects operational state changes.

Evaluation methods:
- Functional scenario testing.
- Endpoint request/response verification.
- Interface observation and consistency checks.


4.9 Software development and testing tools (if applicable)
Development Tools:
- IDE/editor for coding and debugging.
- Version control tools for iterative changes.
- Terminal environments for build/run commands.

Testing Tools:
- API request tools (or command-line request utilities).
- Browser developer tools for UI and network inspection.
- Unit/integration test support where available.

[PHOTO PROMPT - PLACE AFTER 4.9]
Insert Figure 4.9: Toolchain Snapshot.
Required photo type: Screenshots of IDE, terminal tests, and browser dev tools.


4.10 System Testing and Documentation
Testing scope:
- Unit-level checks for helper logic where applicable.
- Integration tests for frontend-backend contracts.
- End-to-end tests for full session workflow.
- UI validation for dashboard readability and behavior.

Documentation scope:
- Setup instructions.
- API endpoint definitions.
- Database schema notes.
- User usage guide (operator and admin).


4.11 Results and Discussion (If applicable)
Results indicate that the implemented system provides working real-time tracking with measurable outputs and operational visibility.

Discussion highlights:
- Architecture is suitable for academic and pilot institutional use.
- Core objectives of session control, telemetry ingestion, and admin visibility are satisfied.
- Future enhancements should prioritize production hardening, richer analytics, and broader field validation.

[PHOTO PROMPT - PLACE AFTER 4.11]
Insert Figure 4.11: Results Dashboard and Discussion Evidence.
Required photo type: Screenshot of live metrics and a short captioned interpretation chart.


====================================================================
CHAPTER FIVE: CONCLUSION AND RECOMMENDATIONS
====================================================================

5.1 Conclusion
The project successfully delivers a real-time student sports tracking platform that integrates telemetry collection, backend processing, and live administrative monitoring. The system demonstrates practical value for institutional sports supervision by enabling data-informed oversight, faster intervention, and structured session documentation.

The implemented architecture supports offline-first behavior, live analytics display, and modular extensibility. Overall, the project meets core objectives for design, implementation, and operational testing.


5.2 Recommendation
Recommended next steps:
- Introduce full production security hardening and role-based access.
- Add advanced filtering and anomaly detection models.
- Expand wearable-native integrations for richer physiological signals.
- Implement long-term reporting dashboards and archival policies.
- Conduct broader field deployment across multiple sports cohorts.


5.3 Contribution to Knowledge
This work contributes to knowledge by:
- Demonstrating a practical architecture for real-time campus sports tracking.
- Showing how offline-first and live monitoring can be combined in one system.
- Providing a replicable implementation model for similar institutions.
- Presenting an academic-to-practical pathway from methodology to deployable prototype.

[PHOTO PROMPT - PLACE AFTER 5.3]
Insert Figure 5.3: Contribution Summary Graphic.
Required photo type: Academic infographic summarizing novelty, impact, and future extension.
Suggested AI prompt: "Create an academic contribution infographic for a real-time university sports tracking project, highlighting innovation, practical impact, and future research directions."


====================================================================
MASTER PHOTO/FIGURE PLACEMENT CHECKLIST
====================================================================
Use this checklist while finalizing your report document:
- Figure 3.1: Problem Context Diagram
- Figure 3.2: Methodology Flowchart
- Figure 3.3: Existing System Illustration
- Figure 3.4: Proposed Workflow Diagram
- Figure 3.5: Significance vs Challenges Matrix
- Figure 3.6: Data Collection Pipeline
- Figure 3.7: Dataset Sample Table
- Figure 3.8A: Structural Module Diagram
- Figure 3.8B: Database ER Diagram
- Figure 3.8C: Interface Mockup Board
- Figure 3.9: Materials and Method Grid
- Figure 3.10: System Architecture Diagram
- Figure 3.11A/B/C: UML Diagrams
- Figure 3.12: Performance Metrics Dashboard
- Figure 4.1: Implementation Environment Overview
- Figure 4.6: Deployment Topology
- Figure 4.9: Toolchain Snapshot
- Figure 4.11: Results and Discussion Evidence
- Figure 5.3: Contribution Summary Graphic

END OF DETAILED SUMMARY
