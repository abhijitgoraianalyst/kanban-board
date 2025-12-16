export type TaskStatus = 'backlog' | 'todo' | 'in-progress' | 'done' | 'archived'
export type TaskPriority = 'low' | 'medium' | 'high'
export type RecurrenceRule = 'none' | 'daily' | 'weekly' | 'monthly'

export interface Subtask {
    id: string
    title: string
    completed: boolean
}

export interface Project {
    id: string
    user_id: string
    name: string
    color: string
    created_at: string
}

export interface Task {
    id: string
    user_id: string
    title: string
    description?: string
    status: TaskStatus
    priority: TaskPriority
    due_date?: string
    tags: string[]
    project_id?: string
    subtasks: Subtask[]
    is_recurring: boolean
    recurrence_rule: RecurrenceRule
    estimated_mins?: number
    created_at: string
    updated_at: string
}

export interface Database {
    public: {
        Tables: {
            projects: {
                Row: Project
                Insert: Omit<Project, 'id' | 'created_at'>
                Update: Partial<Omit<Project, 'id' | 'created_at'>>
            }
            tasks: {
                Row: Task
                Insert: Omit<Task, 'id' | 'created_at' | 'updated_at'>
                Update: Partial<Omit<Task, 'id' | 'created_at' | 'updated_at'>>
            }
        }
    }
}
