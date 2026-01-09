# ClientFlow macOS App - API Contracts

This document summarizes the Agent API contracts extracted from the web app repo for implementation in the macOS app.

## Authentication

All API requests require these headers:
- `x-agent-key`: API key stored in environment (AGENT_API_KEY)
- `x-user-id`: Target user ID (string format like 'user_2oz...')
- `x-request-id`: Optional UUID for request tracking
- `x-idempotency-key`: Optional UUID for write operations (KV-backed deduplication)

Base URL: `https://app.noteware.dev/api/agent`

## Data Models (Mirror from invoices-nextjs/lib/types/task.ts)

### Project
```swift
struct Project: Codable {
    let id: Int
    let client_id: Int
    let name: String
    let description: String?
    let status: ProjectStatus  // "active" | "archived"
    let created_at: String
    let updated_at: String
}
```

### TaskList
```swift
struct TaskList: Codable {
    let id: Int
    let project_id: Int
    let name: String
    let position: Int
    let created_at: String
    let updated_at: String
}
```

### Task
```swift
struct Task: Codable {
    let id: Int?  // Optional for creation
    let uuid: String
    let user_id: String  // Can be number or string
    let client_id: Int?
    let title: String
    let description: String?
    let metadata_json: String?
    let metadata: [String: AnyCodable]?
    let created_date: String
    let task_date: String?
    let due_date: String?
    let due_date_end: String?
    let completed_date: String?
    let status: TaskStatus  // See enum below
    let position: Int?
    let priority: TaskPriority  // "low" | "medium" | "high"
    let project_id: Int?
    let project_name: String?
    let list_id: Int?
    let parent_id: Int?
    let subtasks: [Task]?
    let media_url: String?
    let media_type: String?
    let original_filename: String?
    let service_category_id: Int?
    let time_spent_hours: Double?
    let invoice_id: Int?
    let is_billable: Bool?
    let is_archived: Bool?
    let source: TaskSource?
    let source_reference: String?
    let awaiting_response_from: AwaitingResponseFrom?
    let labels: [TaskLabelAssignment]?
    let created_at: String?
    let updated_at: String?
    // Client info (populated from JOINs)
    let client_name: String?
    let client_short_name: String?
    let client_company_name: String?
    let client_first_name: String?
    let client_last_name: String?
    let client_logo_url: String?
    let client_type: ClientType?
    // Service category info
    let service_category_name: String?
    let service_category_short_name: String?
    let service_rate_per_hour: Double?
    let service_currency: String?
    // Invoice info
    let invoice_number: String?
}
```

### Enums

```swift
enum TaskStatus: String, Codable {
    case not_started = "not_started"
    case pending = "pending"  // Legacy, maps to not_started
    case in_progress = "in_progress"
    case needing_review = "needing_review"
    case review = "review"  // Legacy, maps to needing_review
    case completed = "completed"
    case cancelled = "cancelled"
    case billed = "billed"
}

enum TaskPriority: String, Codable {
    case low = "low"
    case medium = "medium"
    case high = "high"
}

enum TaskSource: String, Codable {
    case manual = "manual"
    case email = "email"
    case telegram = "telegram"
    case api = "api"
    case gmail = "gmail"
    case upload = "upload"
}

enum AwaitingResponseFrom: String, Codable {
    case admin = "admin"
    case client = "client"
}

enum ProjectStatus: String, Codable {
    case active = "active"
    case archived = "archived"
}

enum ClientType: String, Codable {
    case individual = "individual"
    case organization = "organization"
}
```

### TaskComment
```swift
struct TaskComment: Codable {
    let id: Int
    let task_id: Int
    let user_id: String
    let user_name: String
    let user_role: UserRole  // "admin" | "client"
    let comment_text: String
    let created_at: String
    let edited_at: String?
    let is_edited: Bool
    let attachments: [CommentAttachment]
    let can_edit: Bool
    let can_delete: Bool
    let parent_comment_id: Int?
    let replies: [TaskComment]?
    let awaiting_response_from: AwaitingResponseFrom?
}
```

### TaskAttachment
```swift
struct TaskAttachment: Codable {
    let id: Int
    let task_uuid: String
    let file_url: String
    let file_name: String
    let file_type: String
    let file_size: Int
    let uploaded_by: String
    let created_at: String
}
```

### TaskLabel & TaskLabelAssignment
```swift
struct TaskLabel: Codable {
    let id: Int?
    let user_id: String
    let name: String
    let color: String
    let description: String?
    let created_at: String?
    let updated_at: String?
}

struct TaskLabelAssignment: Codable {
    let id: Int?
    let task_id: Int
    let label_id: Int
    let label: TaskLabel?
    let created_at: String?
}
```

## API Endpoints

### Projects

**GET /projects**
- Query: `client_id` (optional Int)
- Response: `{ "projects": [Project] }`

**GET /projects/summary**
- Response: `{ "projects": [ProjectWithTaskCount] }`

**GET /projects/{id}**
- Response: `{ "project": Project }`

**POST /projects**
- Body: `{ "client_id": Int, "name": String, "description": String? }`
- Response: `{ "project": Project }` (201)

**PATCH /projects/{id}**
- Body: Partial Project update
- Response: `{ "project": Project }`

**DELETE /projects/{id}**
- Response: 204

**GET /projects/{id}/lists**
- Response: `{ "lists": [TaskList] }`

**POST /projects/{id}/lists**
- Body: `{ "name": String }`
- Response: `{ "list": TaskList }` (201)

**GET /projects/{id}/tasks**
- Response: `{ "tasks": [Task] }`

### Tasks

**GET /tasks**
- Query params: `project_id`, `list_id`, `status`, `priority`
- Response: `{ "tasks": [Task] }`

**GET /tasks/{uuid}**
- Response: `{ "task": TaskWithComments }`

**POST /tasks**
- Body: CreateTaskRequest (see TypeScript interface)
- Response: `{ "success": true, "task": Task, "meta": { "request_id": String, "created": true } }` (201)
- Supports `x-idempotency-key`

**PATCH /tasks/{uuid}**
- Body: UpdateTaskRequest (partial)
- Response: `{ "task": Task }`

**DELETE /tasks/{uuid}**
- Response: 204

**POST /tasks/{uuid}/move**
- Body: `{ "list_id": Int?, "status": TaskStatus?, "position": Int? }`
- Response: `{ "task": Task }`

### Comments

**GET /tasks/{uuid}/comments**
- Headers: `x-user-role` ("admin" | "client", default "client")
- Response: `{ "comments": [TaskComment] }`

**POST /tasks/{uuid}/comments**
- Headers: `x-user-name` (optional), `x-user-role`
- Body: `{ "comment_text": String, "attachment_ids": [Int]?, "parent_comment_id": Int? }`
- Response: `{ "success": true, "comment": TaskComment, "meta": { "request_id": String, "created": true } }` (201)
- Supports `x-idempotency-key`

**PATCH /tasks/{uuid}/comments/{commentId}**
- Body: `{ "comment_text": String, "attachment_ids": [Int]? }`
- Response: `{ "comment": TaskComment }`

**DELETE /tasks/{uuid}/comments/{commentId}**
- Response: 204

### Attachments

**GET /tasks/{uuid}/attachments**
- Response: `{ "attachments": [TaskAttachment] }`

**POST /tasks/{uuid}/attachments**
- Content-Type: multipart/form-data
- Body: file upload
- Response: `{ "attachment": TaskAttachment }` (201)

**DELETE /tasks/{uuid}/attachments/{id}**
- Response: 204

## Error Responses

Standard error format:
```json
{ "error": "Error message string" }
```

Common HTTP status codes:
- 400: Bad Request (missing required fields, invalid data)
- 401: Unauthorized (invalid/missing x-agent-key)
- 404: Not Found
- 429: Rate Limited
- 500: Internal Server Error

## Rate Limiting

- Read operations: Limited by user (AGENT_API_READ profile)
- Write operations: Limited by user (AGENT_API_WRITE profile)
- Uses userId as identifier for rate limiting

## Idempotency

- Supported on write operations (POST/PATCH) via `x-idempotency-key`
- Responses cached for 10 minutes in KV store
- Prevents duplicate operations on retries/timeouts
- Gracefully degrades if KV not configured

## Request/Response Patterns

All responses follow this structure:
- Success: `{ "data_field": Data }` (data field varies by endpoint)
- Error: `{ "error": "message" }`

Task creation includes metadata:
```json
{
  "success": true,
  "task": Task,
  "meta": {
    "request_id": "uuid",
    "created": true
  }
}
```

## Implementation Notes

1. **Header Requirements**: All requests must include x-agent-key and x-user-id
2. **UUID vs ID**: Tasks use UUID for external API, numeric ID internally
3. **Optional Fields**: Use Optional types in Swift for nullable fields
4. **Date Handling**: All dates are ISO strings, use DateFormatter for parsing
5. **Metadata**: Generic [String: AnyCodable] for flexible metadata field
6. **Status Aliases**: 'pending' maps to 'not_started', 'review' maps to 'needing_review'
7. **Client Info**: Populated via JOINs, may be null if not requested
8. **Validation**: Server validates required fields and data types
9. **Rate Limiting**: Applied per user, not per API key