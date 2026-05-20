// ============================================
// VoiceLog - Silent Call Recorder
// Pure JavaScript Audio Recording Engine
// ============================================

// --- State ---
let isRecording = false;
let mediaRecorder = null;
let audioChunks = [];
let recordingStartTime = null;
let timerInterval = null;
let audioStream = null;
let analyser = null;
let animationId = null;

// Recordings storage
let recordings = JSON.parse(localStorage.getItem('voicelog_recordings') || '[]');
let currentlyPlaying = null; // { audio, id, progressInterval }

// --- DOM Elements ---
const recBtn = document.getElementById('recBtn');
const recBtnInner = document.getElementById('recBtnInner');
const micIcon = document.getElementById('micIcon');
const stopIcon = document.getElementById('stopIcon');
const recLabel = document.getElementById('recLabel');
const timerEl = document.getElementById('timer');
const timerLabel = document.getElementById('timerLabel');
const statusDot = document.getElementById('statusDot');
const statusText = document.getElementById('statusText');
const visualizerContainer = document.getElementById('visualizerContainer');
const waveCanvas = document.getElementById('waveCanvas');
const recordingsList = document.getElementById('recordingsList');
const recordingCount = document.getElementById('recordingCount');
const emptyState = document.getElementById('emptyState');
const errorModal = document.getElementById('errorModal');
const errorMessage = document.getElementById('errorMessage');

// Canvas setup
const canvasCtx = waveCanvas.getContext('2d');

// --- Initialize ---
window.addEventListener('DOMContentLoaded', () => {
    renderRecordings();
    drawIdleWave();
});

// --- Main Toggle ---
async function toggleRecording() {
    if (isRecording) {
        stopRecording();
    } else {
        await startRecording();
    }
}

// --- Start Recording ---
async function startRecording() {
    try {
        // Request microphone
        audioStream = await navigator.mediaDevices.getUserMedia({
            audio: {
                echoCancellation: false,
                noiseSuppression: false,
                autoGainControl: true,
                sampleRate: 44100
            }
        });

        // Create MediaRecorder
        const mimeType = MediaRecorder.isTypeSupported('audio/webm;codecs=opus')
            ? 'audio/webm;codecs=opus'
            : 'audio/webm';

        mediaRecorder = new MediaRecorder(audioStream, { mimeType });
        audioChunks = [];

        mediaRecorder.ondataavailable = (e) => {
            if (e.data.size > 0) {
                audioChunks.push(e.data);
            }
        };

        mediaRecorder.onstop = () => {
            saveRecording();
        };

        // Start
        mediaRecorder.start(1000); // Collect data every 1 second
        isRecording = true;
        recordingStartTime = Date.now();

        // Update UI
        setRecordingUI(true);

        // Start timer
        timerInterval = setInterval(updateTimer, 100);

        // Start visualizer
        setupVisualizer(audioStream);

    } catch (err) {
        console.error('Microphone access error:', err);
        let msg = 'Could not access microphone. ';

        if (err.name === 'NotAllowedError') {
            msg += 'Please tap the lock icon in your browser address bar and allow microphone access.';
        } else if (err.name === 'NotFoundError') {
            msg += 'No microphone found on this device.';
        } else if (location.protocol !== 'https:' && location.hostname !== 'localhost') {
            msg += 'IMPORTANT: Microphone requires HTTPS. Make sure you access this page via https:// URL.';
        } else {
            msg += err.message;
        }

        showErrorModal(msg);
    }
}

// --- Stop Recording ---
function stopRecording() {
    if (!mediaRecorder || mediaRecorder.state === 'inactive') return;

    mediaRecorder.stop();
    isRecording = false;

    // Stop all mic tracks
    if (audioStream) {
        audioStream.getTracks().forEach(track => track.stop());
        audioStream = null;
    }

    // Stop timer
    clearInterval(timerInterval);
    timerInterval = null;

    // Stop visualizer
    cancelAnimationFrame(animationId);
    analyser = null;

    // Reset UI
    setRecordingUI(false);
}

// --- Save Recording ---
function saveRecording() {
    if (audioChunks.length === 0) return;

    const blob = new Blob(audioChunks, { type: 'audio/webm;codecs=opus' });
    const duration = recordingStartTime ? Math.floor((Date.now() - recordingStartTime) / 1000) : 0;

    if (duration < 1) return; // Don't save very short recordings

    // Convert blob to base64 for localStorage persistence
    const reader = new FileReader();
    reader.onloadend = () => {
        const base64data = reader.result;

        const recording = {
            id: 'rec_' + Date.now(),
            title: 'Recording ' + (recordings.length + 1),
            date: new Date().toISOString(),
            duration: duration,
            data: base64data
        };

        recordings.unshift(recording);

        // Keep max 50 recordings to avoid localStorage limits
        if (recordings.length > 50) {
            recordings = recordings.slice(0, 50);
        }

        try {
            localStorage.setItem('voicelog_recordings', JSON.stringify(recordings));
        } catch (e) {
            // localStorage full - remove oldest
            recordings = recordings.slice(0, 20);
            localStorage.setItem('voicelog_recordings', JSON.stringify(recordings));
        }

        renderRecordings();

        // Reset timer display
        timerEl.textContent = '00:00';
        timerLabel.textContent = 'Recording saved!';
        setTimeout(() => {
            timerLabel.textContent = 'Tap the button to start recording';
        }, 2500);
    };

    reader.readAsDataURL(blob);
}

// --- Timer ---
function updateTimer() {
    if (!recordingStartTime) return;
    const elapsed = Math.floor((Date.now() - recordingStartTime) / 1000);
    const mins = String(Math.floor(elapsed / 60)).padStart(2, '0');
    const secs = String(elapsed % 60).padStart(2, '0');
    timerEl.textContent = `${mins}:${secs}`;
}

// --- Visualizer ---
function setupVisualizer(stream) {
    const audioCtx = new (window.AudioContext || window.webkitAudioContext)();
    const source = audioCtx.createMediaStreamSource(stream);
    analyser = audioCtx.createAnalyser();
    analyser.fftSize = 256;
    source.connect(analyser);

    drawWave();
}

function drawWave() {
    if (!analyser) return;

    animationId = requestAnimationFrame(drawWave);

    const bufferLength = analyser.frequencyBinCount;
    const dataArray = new Uint8Array(bufferLength);
    analyser.getByteTimeDomainData(dataArray);

    const width = waveCanvas.width;
    const height = waveCanvas.height;

    canvasCtx.clearRect(0, 0, width, height);

    // Draw waveform
    canvasCtx.lineWidth = 2;
    canvasCtx.strokeStyle = '#10b981';
    canvasCtx.shadowBlur = 8;
    canvasCtx.shadowColor = 'rgba(16, 185, 129, 0.5)';
    canvasCtx.beginPath();

    const sliceWidth = width / bufferLength;
    let x = 0;

    for (let i = 0; i < bufferLength; i++) {
        const v = dataArray[i] / 128.0;
        const y = (v * height) / 2;

        if (i === 0) {
            canvasCtx.moveTo(x, y);
        } else {
            canvasCtx.lineTo(x, y);
        }
        x += sliceWidth;
    }

    canvasCtx.lineTo(width, height / 2);
    canvasCtx.stroke();
    canvasCtx.shadowBlur = 0;
}

function drawIdleWave() {
    const width = waveCanvas.width;
    const height = waveCanvas.height;
    canvasCtx.clearRect(0, 0, width, height);
    canvasCtx.lineWidth = 1.5;
    canvasCtx.strokeStyle = 'rgba(16, 185, 129, 0.3)';
    canvasCtx.beginPath();
    canvasCtx.moveTo(0, height / 2);
    canvasCtx.lineTo(width, height / 2);
    canvasCtx.stroke();
}

// --- UI State ---
function setRecordingUI(recording) {
    if (recording) {
        recBtn.classList.add('recording');
        recLabel.classList.add('recording');
        recLabel.textContent = 'TAP TO STOP';
        micIcon.classList.add('hidden');
        stopIcon.classList.remove('hidden');
        timerEl.classList.add('recording');
        timerLabel.textContent = 'Recording in progress...';
        statusDot.classList.add('recording');
        statusText.textContent = 'Recording...';
        visualizerContainer.classList.add('active');
    } else {
        recBtn.classList.remove('recording');
        recLabel.classList.remove('recording');
        recLabel.textContent = 'TAP TO RECORD';
        micIcon.classList.remove('hidden');
        stopIcon.classList.add('hidden');
        timerEl.classList.remove('recording');
        statusDot.classList.remove('recording');
        statusText.textContent = 'Ready to Record';
        visualizerContainer.classList.remove('active');
        drawIdleWave();
    }
}

// --- Render Recordings ---
function renderRecordings() {
    recordingCount.textContent = recordings.length;

    if (recordings.length === 0) {
        emptyState.classList.remove('hidden');
        // Remove all cards but keep empty state
        const cards = recordingsList.querySelectorAll('.rec-card');
        cards.forEach(c => c.remove());
        return;
    }

    emptyState.classList.add('hidden');

    // Clear and rebuild
    recordingsList.innerHTML = '';

    recordings.forEach((rec, index) => {
        const card = document.createElement('div');
        card.className = 'rec-card';
        card.id = 'card-' + rec.id;

        const dateStr = formatDate(rec.date);
        const durStr = formatDuration(rec.duration);

        card.innerHTML = `
            <div class="rec-card-top">
                <span class="rec-card-title">${rec.title}</span>
                <span class="rec-card-date">${dateStr}</span>
            </div>
            <div class="rec-card-duration">${durStr}</div>
            <div class="rec-card-controls">
                <button class="play-btn" id="play-${rec.id}" onclick="togglePlay('${rec.id}')">
                    <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="currentColor">
                        <polygon points="6,3 20,12 6,21"/>
                    </svg>
                </button>
                <div class="rec-progress" id="progress-${rec.id}" onclick="seekAudio(event, '${rec.id}')">
                    <div class="rec-progress-bar" id="bar-${rec.id}"></div>
                </div>
                <div class="rec-card-actions">
                    <button class="action-btn download" onclick="downloadRecording('${rec.id}')" title="Download">
                        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                            <path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/>
                            <polyline points="7 10 12 15 17 10"/>
                            <line x1="12" y1="15" x2="12" y2="3"/>
                        </svg>
                    </button>
                    <button class="action-btn delete" onclick="deleteRecording('${rec.id}')" title="Delete">
                        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                            <polyline points="3 6 5 6 21 6"/>
                            <path d="M19 6l-1 14a2 2 0 0 1-2 2H8a2 2 0 0 1-2-2L5 6"/>
                            <path d="M10 11v6"/>
                            <path d="M14 11v6"/>
                        </svg>
                    </button>
                </div>
            </div>
        `;

        recordingsList.appendChild(card);
    });
}

// --- Playback ---
function togglePlay(id) {
    const rec = recordings.find(r => r.id === id);
    if (!rec) return;

    // If something else is playing, stop it
    if (currentlyPlaying && currentlyPlaying.id !== id) {
        stopCurrentPlayback();
    }

    if (currentlyPlaying && currentlyPlaying.id === id) {
        // Toggle pause/resume
        if (currentlyPlaying.audio.paused) {
            currentlyPlaying.audio.play();
            setPlayBtnIcon(id, 'pause');
        } else {
            currentlyPlaying.audio.pause();
            setPlayBtnIcon(id, 'play');
        }
        return;
    }

    // Start new playback
    const audio = new Audio(rec.data);

    audio.onended = () => {
        stopCurrentPlayback();
    };

    audio.ontimeupdate = () => {
        if (!audio.duration) return;
        const pct = (audio.currentTime / audio.duration) * 100;
        const bar = document.getElementById('bar-' + id);
        if (bar) bar.style.width = pct + '%';
    };

    audio.play().catch(err => {
        console.error('Playback error:', err);
    });

    currentlyPlaying = { audio, id };
    setPlayBtnIcon(id, 'pause');
}

function stopCurrentPlayback() {
    if (!currentlyPlaying) return;

    currentlyPlaying.audio.pause();
    currentlyPlaying.audio.currentTime = 0;

    const bar = document.getElementById('bar-' + currentlyPlaying.id);
    if (bar) bar.style.width = '0%';

    setPlayBtnIcon(currentlyPlaying.id, 'play');
    currentlyPlaying = null;
}

function seekAudio(event, id) {
    if (!currentlyPlaying || currentlyPlaying.id !== id) return;

    const progressEl = event.currentTarget;
    const rect = progressEl.getBoundingClientRect();
    const pct = (event.clientX - rect.left) / rect.width;

    if (currentlyPlaying.audio.duration) {
        currentlyPlaying.audio.currentTime = pct * currentlyPlaying.audio.duration;
    }
}

function setPlayBtnIcon(id, state) {
    const btn = document.getElementById('play-' + id);
    if (!btn) return;

    if (state === 'pause') {
        btn.innerHTML = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="currentColor">
            <rect x="5" y="3" width="5" height="18" rx="1"/>
            <rect x="14" y="3" width="5" height="18" rx="1"/>
        </svg>`;
    } else {
        btn.innerHTML = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="currentColor">
            <polygon points="6,3 20,12 6,21"/>
        </svg>`;
    }
}

// --- Download ---
function downloadRecording(id) {
    const rec = recordings.find(r => r.id === id);
    if (!rec) return;

    // Convert base64 data URL to blob
    const byteString = atob(rec.data.split(',')[1]);
    const mimeType = rec.data.split(',')[0].split(':')[1].split(';')[0];
    const ab = new ArrayBuffer(byteString.length);
    const ia = new Uint8Array(ab);
    for (let i = 0; i < byteString.length; i++) {
        ia[i] = byteString.charCodeAt(i);
    }
    const blob = new Blob([ab], { type: mimeType });

    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = rec.title.replace(/\s+/g, '_') + '.webm';
    document.body.appendChild(a);
    a.click();
    document.body.removeChild(a);
    URL.revokeObjectURL(url);
}

// --- Delete ---
function deleteRecording(id) {
    if (currentlyPlaying && currentlyPlaying.id === id) {
        stopCurrentPlayback();
    }

    recordings = recordings.filter(r => r.id !== id);
    localStorage.setItem('voicelog_recordings', JSON.stringify(recordings));
    renderRecordings();
}

// --- Error Modal ---
function showErrorModal(msg) {
    errorMessage.textContent = msg;
    errorModal.classList.remove('hidden');
}

function closeErrorModal() {
    errorModal.classList.add('hidden');
}

// --- Helpers ---
function formatDuration(secs) {
    const m = Math.floor(secs / 60);
    const s = secs % 60;
    return `${String(m).padStart(2, '0')}:${String(s).padStart(2, '0')}`;
}

function formatDate(isoString) {
    const d = new Date(isoString);
    const now = new Date();
    const diff = now - d;

    if (diff < 60000) return 'Just now';
    if (diff < 3600000) return Math.floor(diff / 60000) + ' min ago';
    if (diff < 86400000) return Math.floor(diff / 3600000) + ' hr ago';

    return d.toLocaleDateString('en-US', {
        month: 'short',
        day: 'numeric',
        hour: '2-digit',
        minute: '2-digit'
    });
}
