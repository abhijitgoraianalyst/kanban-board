'use client';

import React, { useState, useEffect } from 'react';
import { Mic, MicOff, Loader2, Sparkles } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { createClient } from '@/lib/supabase/client';

interface VoiceAgentProps {
    onTaskCreated: () => void;
}

export function VoiceAgent({ onTaskCreated }: VoiceAgentProps) {
    const [isListening, setIsListening] = useState(false);
    const [isProcessing, setIsProcessing] = useState(false);
    const [transcript, setTranscript] = useState('');
    const supabase = createClient();

    useEffect(() => {
        // Check browser support
        if (!('webkitSpeechRecognition' in window) && !('SpeechRecognition' in window)) {
            return;
        }
    }, []);

    const processVoiceCommand = async (text: string) => {
        setIsProcessing(true);
        try {
            const apiKey = process.env.NEXT_PUBLIC_GEMINI_API_KEY;
            if (!apiKey) {
                throw new Error('Gemini API Key is missing. Please add NEXT_PUBLIC_GEMINI_API_KEY to .env.local');
            }

            const prompt = `
        Time: ${new Date().toISOString()}
        Extract a task from this voice command: "${text}"
        Return JSON ONLY: { "title": "string", "priority": "low"|"medium"|"high", "due_date": "YYYY-MM-DD"|null, "description": "string" }
        If no due date mentioned, return null. Default priority is medium.
      `;

            const response = await fetch(
                `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash-preview-09-2025:generateContent?key=${apiKey}`,
                {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/json' },
                    body: JSON.stringify({
                        contents: [{ parts: [{ text: prompt }] }],
                        generationConfig: { responseMimeType: "application/json" }
                    })
                }
            );

            if (!response.ok) {
                const errText = await response.text();
                throw new Error(`Gemini API Error (${response.status}): ${errText}`);
            }

            const data = await response.json();
            const resultText = data.candidates?.[0]?.content?.parts?.[0]?.text;

            if (!resultText) throw new Error('No valid response from AI');

            const taskData = JSON.parse(resultText);

            // Verify Auth
            const { data: { user } } = await supabase.auth.getUser();
            if (!user) throw new Error('User not authenticated');

            // Create Task in Supabase
            const { error } = await supabase.from('tasks').insert({
                title: taskData.title,
                description: taskData.description,
                priority: taskData.priority,
                due_date: taskData.due_date,
                user_id: user.id,
                status: 'todo',
            } as any);

            if (error) throw error;

            alert(`Task Created: "${taskData.title}"`);
            onTaskCreated();

        } catch (error: any) {
            console.error('Voice Error:', error);
            alert(`Error: ${error.message || 'Failed to process voice command'}`);
        } finally {
            setIsProcessing(false);
            setTranscript('');
        }
    };

    const toggleListening = () => {
        if (isListening) {
            setIsListening(false);
            window.location.reload();
            return;
        }

        const SpeechRecognition = (window as any).SpeechRecognition || (window as any).webkitSpeechRecognition;
        if (!SpeechRecognition) {
            alert('Voice recognition is not supported in this browser.');
            return;
        }

        const recognition = new SpeechRecognition();
        recognition.continuous = false;
        recognition.interimResults = true;
        recognition.lang = 'en-US';

        recognition.onstart = () => {
            setIsListening(true);
            setTranscript('');
        };

        recognition.onresult = (event: any) => {
            let interim = '';
            let final = '';
            for (let i = event.resultIndex; i < event.results.length; ++i) {
                if (event.results[i].isFinal) final += event.results[i][0].transcript;
                else interim += event.results[i][0].transcript;
            }
            setTranscript(final || interim);

            if (final) {
                recognition.stop();
                setIsListening(false);
                processVoiceCommand(final);
            }
        };

        recognition.onerror = (event: any) => {
            console.error('Speech recognition error', event.error);
            setIsListening(false);
        };

        recognition.onend = () => {
            setIsListening(false);
        };

        recognition.start();
    };

    if (!('webkitSpeechRecognition' in window) && !('SpeechRecognition' in window)) {
        return null;
    }

    return (
        <>
            <Button
                variant={isListening ? "destructive" : "secondary"}
                size="icon"
                className={`fixed bottom-6 right-20 h-14 w-14 rounded-full shadow-xl transition-all ${isListening ? 'animate-pulse scale-110' : ''}`}
                onClick={toggleListening}
                disabled={isProcessing}
            >
                {isProcessing ? (
                    <Loader2 className="h-6 w-6 animate-spin" />
                ) : isListening ? (
                    <MicOff className="h-6 w-6" />
                ) : (
                    <Mic className="h-6 w-6" />
                )}
            </Button>

            {/* Voice Transcript Overlay */}
            {(isListening || isProcessing) && (
                <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 backdrop-blur-sm">
                    <div className="w-full max-w-md bg-white dark:bg-gray-800 rounded-3xl p-8 shadow-2xl text-center space-y-6 animate-in zoom-in-95 duration-200">
                        <div className={`mx-auto w-20 h-20 rounded-full flex items-center justify-center ${isProcessing ? 'bg-blue-100 text-blue-600' : 'bg-red-100 text-red-600'}`}>
                            {isProcessing ? <Sparkles className="h-10 w-10 animate-spin" /> : <Mic className="h-10 w-10 animate-pulse" />}
                        </div>

                        <div className="space-y-2">
                            <h3 className="text-2xl font-bold text-gray-900 dark:text-white">
                                {isProcessing ? 'Processing...' : 'Listening...'}
                            </h3>
                            <p className="text-lg font-medium text-gray-600 dark:text-gray-300 min-h-[3rem]">
                                "{transcript || 'Say something like "Buy milk tomorrow"'}"
                            </p>
                        </div>

                        {isListening && (
                            <Button variant="outline" onClick={() => window.location.reload()} className="rounded-full px-8">
                                Cancel
                            </Button>
                        )}
                    </div>
                </div>
            )}
        </>
    );
}
