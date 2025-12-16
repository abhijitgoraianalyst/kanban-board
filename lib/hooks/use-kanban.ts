import { createClient } from '@/lib/supabase/client'
import { Project, Task, TaskStatus } from '@/types/database'
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query'

// Projects
export const useProjects = () => {
    const supabase = createClient()

    return useQuery({
        queryKey: ['projects'],
        queryFn: async () => {
            const { data, error } = await supabase
                .from('projects')
                .select('*')
                .order('name')

            if (error) throw error
            return data as Project[]
        }
    })
}

// Tasks
export const useTasks = (projectId?: string) => {
    const supabase = createClient()

    return useQuery({
        queryKey: ['tasks', projectId],
        queryFn: async () => {
            let query = supabase.from('tasks').select('*')
            if (projectId) {
                query = query.eq('project_id', projectId)
            }

            const { data, error } = await query

            if (error) throw error
            return data as Task[]
        }
    })
}

// Mutations
export const useTaskMutations = () => {
    const supabase = createClient()
    const queryClient = useQueryClient()

    const addTask = useMutation({
        mutationFn: async (task: Partial<Task>) => {
            const { data: { user } } = await supabase.auth.getUser()
            if (!user) throw new Error('User not authenticated')

            const { data, error } = await supabase
                .from('tasks')
                .insert({ ...task, user_id: user.id })
                .select()
                .single()

            if (error) throw error
            return data
        },
        onSuccess: () => {
            queryClient.invalidateQueries({ queryKey: ['tasks'] })
        }
    })

    const updateTask = useMutation({
        mutationFn: async ({ id, ...updates }: Partial<Task> & { id: string }) => {
            const { data, error } = await supabase
                .from('tasks')
                .update(updates)
                .eq('id', id)
                .select()
                .single()

            if (error) throw error
            return data
        },
        onSuccess: () => {
            queryClient.invalidateQueries({ queryKey: ['tasks'] })
        }
    })

    const deleteTask = useMutation({
        mutationFn: async (id: string) => {
            const { error } = await supabase
                .from('tasks')
                .delete()
                .eq('id', id)

            if (error) throw error
        },
        onSuccess: () => {
            queryClient.invalidateQueries({ queryKey: ['tasks'] })
        }
    })

    return { addTask, updateTask, deleteTask }
}
