<template>
  <div class="scheduler-container">
    
    <!-- Header & Toggle -->
    <header class="header">
      <div class="brand">
        <span class="logo-icon">🐾</span>
        <h2>Collar Scholars</h2>
      </div>
      
      <div class="role-toggle">
        <span :class="{ 'active': !isRaiser }">Sitter</span>
        <label class="toggle-switch">
          <input type="checkbox" v-model="isRaiser" />
          <span class="slider"></span>
        </label>
        <span :class="{ 'active': isRaiser }">Raiser</span>
      </div>
    </header>

    <!-- Action Areas -->
    <div v-if="isRaiser" class="action-area raiser-header">
      <div class="action-text">
        <h3>Manage Shift Schedule</h3>
        <p>Create new times or tap an existing shift to edit/delete.</p>
      </div>
      <button class="btn-action" @click="openCreateModal">
        + Create New Time Slot
      </button>
    </div>
    <div v-else class="action-area sitter-header">
      <div class="action-text">
        <h3>Available Sitting Opportunities</h3>
        <p>Select a shift below to sign up.</p>
      </div>
      <div class="hours-chip">Earn Service Hours!</div>
    </div>

    <!-- Responsive Grid List -->
    <div class="shifts-wrapper">
      <div v-if="Object.keys(groupedShifts).length === 0" class="empty-state">
        No shifts available right now. Check back later!
      </div>

      <div v-for="(dayShifts, date) in groupedShifts" :key="date" class="day-group">
        <div class="date-header">
          <span class="date-text">{{ date }}</span>
          <span class="date-line"></span>
        </div>
        
        <div class="day-shifts-grid">
          <div 
            v-for="shift in dayShifts" 
            :key="shift.id" 
            class="shift-card"
            :class="{ 
              'clickable': isRaiser || (!shift.sitter || shift.sitter === 'Current User (You)'), 
              'filled': shift.sitter && shift.sitter !== 'Current User (You)',
              'my-shift': shift.sitter === 'Current User (You)',
              'urgent': shift.isHighPriority && !shift.sitter
            }"
            @click="handleShiftClick(shift)"
          >
            <div class="shift-main">
              <div class="avatar">{{ shift.dogName.charAt(0) }}</div>
              <div class="shift-info">
                <span class="dog-name">{{ shift.dogName }}</span>
                <span class="time">{{ formatTime(shift.startTime) }} - {{ formatTime(shift.endTime) }}</span>
                <div class="tags">
                  <span v-if="shift.isHighPriority && !shift.sitter" class="badge urgent-badge">⭐ Priority</span>
                  <span v-if="shift.isRecurring && isRaiser" class="badge recurring">🔁 Weekly</span>
                </div>
              </div>
            </div>
            
            <div class="shift-meta">
              <span class="service-hours">⏱ {{ calculateHours(shift.startTime, shift.endTime) }} hrs</span>
              
              <div class="status-indicator">
                <span v-if="shift.sitter === 'Current User (You)'" class="badge mine">Your Shift</span>
                <span v-else-if="shift.sitter" class="badge filled">Filled by {{ shift.sitter }}</span>
                <span v-else class="badge needed">Open Slot</span>
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>

    <!-- Sitter Sign Up Modal -->
    <div v-if="showSitterModal" class="modal-overlay" @click.self="closeModals">
      <div class="modal">
        <div class="modal-header">
          <h3>Sit for {{ selectedShift?.dogName }} 🐶</h3>
          <button class="close-btn" @click="closeModals">✕</button>
        </div>
        <p class="modal-sub">
          <strong>Need to adjust the time?</strong> You can change the start and end times below if you are only taking a partial shift. (Leftover time will automatically be posted for other sitters).
        </p>
        
        <div class="form-row">
          <div class="form-group modern-input">
            <label>Start Time</label>
            <input type="time" step="900" v-model="sitterForm.startTime" />
          </div>
          <div class="form-group modern-input">
            <label>End Time</label>
            <input type="time" step="900" v-model="sitterForm.endTime" />
          </div>
        </div>

        <div class="reward-box">
          <span>Expected Service Hours:</span>
          <strong>{{ calculateHours(sitterForm.startTime, sitterForm.endTime) }} hrs</strong>
        </div>

        <div class="modal-actions">
          <button class="btn-sitter full-width" @click="confirmSignUp">Confirm Sitting Time</button>
        </div>
      </div>
    </div>

    <!-- Sitter Cancel Sign Up Modal -->
    <div v-if="showCancelModal" class="modal-overlay" @click.self="closeModals">
      <div class="modal">
        <div class="modal-header">
          <h3>Cancel Shift?</h3>
          <button class="close-btn" @click="closeModals">✕</button>
        </div>
        <p class="modal-sub">
          You are currently signed up to sit for <strong>{{ selectedShift?.dogName }}</strong>. Are you sure you want to drop this shift?
        </p>
        <div class="modal-actions form-row">
          <button class="btn-secondary full-width" @click="closeModals">Keep Shift</button>
          <button class="btn-danger full-width" @click="cancelSignUp">Drop Shift</button>
        </div>
      </div>
    </div>

    <!-- Raiser Create/Edit Shift Modal -->
    <div v-if="showRaiserModal" class="modal-overlay" @click.self="closeModals">
      <div class="modal">
        <div class="modal-header">
          <h3>{{ isEditing ? 'Edit Sitting Time' : 'Add Sitting Time' }}</h3>
          <button class="close-btn" @click="closeModals">✕</button>
        </div>
        
        <div class="form-group modern-input">
          <label>Dog's Name</label>
          <input type="text" v-model="raiserForm.dogName" placeholder="e.g. Koi" />
        </div>
        
        <div class="form-group modern-input">
          <label>Date</label>
          <input type="date" v-model="raiserForm.date" />
        </div>
        
        <div class="form-row">
          <div class="form-group modern-input">
            <label>Start Time</label>
            <input type="time" step="900" v-model="raiserForm.startTime" />
          </div>
          <div class="form-group modern-input">
            <label>End Time</label>
            <input type="time" step="900" v-model="raiserForm.endTime" />
          </div>
        </div>

        <div class="form-group custom-checkbox">
          <label>
            <input type="checkbox" v-model="raiserForm.isRecurring" />
            <span class="checkmark indigo-check"></span>
            Make this recurring weekly
          </label>
        </div>

        <div class="form-group custom-checkbox urgent-checkbox">
          <label>
            <input type="checkbox" v-model="raiserForm.isHighPriority" />
            <span class="checkmark orange-check"></span>
            <span class="urgent-text">High Priority (Would really appreciate!)</span>
          </label>
        </div>

        <div class="modal-actions form-row" style="margin-top: 32px;">
          <button v-if="isEditing" class="btn-danger full-width" @click="deleteShift">Delete</button>
          <button class="btn-raiser full-width" @click="saveShift">{{ isEditing ? 'Save Changes' : 'Publish Slot' }}</button>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, computed, reactive } from 'vue'

const isRaiser = ref(false) 
const isEditing = ref(false)
const showSitterModal = ref(false)
const showRaiserModal = ref(false)
const showCancelModal = ref(false)
const selectedShift = ref(null)

const shifts = ref([
  { id: 1, date: '2026-08-25', startTime: '10:00', endTime: '12:30', dogName: 'Koi', isRecurring: false, isHighPriority: false, sitter: null },
  { id: 2, date: '2026-08-25', startTime: '14:00', endTime: '16:00', dogName: 'Bella', isRecurring: true, isHighPriority: false, sitter: 'Emma' },
  { id: 3, date: '2026-08-26', startTime: '09:00', endTime: '11:00', dogName: 'Stash', isRecurring: true, isHighPriority: true, sitter: null },
  { id: 4, date: '2026-08-26', startTime: '13:00', endTime: '17:00', dogName: 'Koi', isRecurring: false, isHighPriority: false, sitter: null }
])

const sitterForm = reactive({ startTime: '', endTime: '' })
const raiserForm = reactive({ dogName: '', date: '', startTime: '', endTime: '', isRecurring: false, isHighPriority: false })

const groupedShifts = computed(() => {
  return shifts.value
    .sort((a, b) => {
      const timeA = new Date(`${a.date}T${a.startTime}`);
      const timeB = new Date(`${b.date}T${b.startTime}`);
      
      // 1. If shifts are on the exact same date, sort Priority to the top (left)
      if (a.date === b.date) {
        if (a.isHighPriority && !b.isHighPriority) return -1;
        if (!a.isHighPriority && b.isHighPriority) return 1;
      }
      
      // 2. Otherwise sort chronologically
      return timeA - timeB;
    })
    .reduce((groups, shift) => {
      const [year, month, day] = shift.date.split('-');
      const dateObj = new Date(year, month - 1, day);
      const dateStr = dateObj.toLocaleDateString('en-US', { weekday: 'long', month: 'long', day: 'numeric' })
      if (!groups[dateStr]) groups[dateStr] = []
      groups[dateStr].push(shift)
      return groups
    }, {})
})

const formatTime = (timeStr) => {
  if (!timeStr) return '';
  const [hours, minutes] = timeStr.split(':');
  const h = parseInt(hours);
  const ampm = h >= 12 ? 'PM' : 'AM';
  const h12 = h % 12 || 12;
  return `${h12}:${minutes} ${ampm}`;
}

const calculateHours = (start, end) => {
  if (!start || !end) return 0;
  const [startH, startM] = start.split(':').map(Number);
  const [endH, endM] = end.split(':').map(Number);
  let diff = (endH + endM/60) - (startH + startM/60);
  if (diff < 0) diff += 24; 
  return Math.max(0, Math.round(diff * 4) / 4); 
}

const getMinutesFromTime = (timeStr) => {
  const [h, m] = timeStr.split(':').map(Number);
  return (h * 60) + m;
}

const handleShiftClick = (shift) => {
  selectedShift.value = shift;
  
  if (isRaiser.value) {
    isEditing.value = true;
    Object.assign(raiserForm, shift);
    showRaiserModal.value = true;
  } else {
    if (shift.sitter === 'Current User (You)') {
      showCancelModal.value = true;
    } else if (!shift.sitter) {
      sitterForm.startTime = shift.startTime;
      sitterForm.endTime = shift.endTime;
      showSitterModal.value = true;
    }
  }
}

const openCreateModal = () => {
  isEditing.value = false;
  showRaiserModal.value = true;
}

const confirmSignUp = () => {
  if (!selectedShift.value) return;
  const index = shifts.value.findIndex(s => s.id === selectedShift.value.id);
  if (index === -1) return;

  const originalShift = shifts.value[index];
  
  const newStartMins = getMinutesFromTime(sitterForm.startTime);
  const newEndMins = getMinutesFromTime(sitterForm.endTime);
  const origStartMins = getMinutesFromTime(originalShift.startTime);
  const origEndMins = getMinutesFromTime(originalShift.endTime);

  if (newStartMins - origStartMins >= 20) {
    shifts.value.push({
      ...originalShift,
      id: Date.now() + Math.random(),
      endTime: sitterForm.startTime,
      sitter: null
    });
  }

  if (origEndMins - newEndMins >= 20) {
    shifts.value.push({
      ...originalShift,
      id: Date.now() + Math.random(),
      startTime: sitterForm.endTime,
      sitter: null
    });
  }

  originalShift.startTime = sitterForm.startTime;
  originalShift.endTime = sitterForm.endTime;
  originalShift.sitter = 'Current User (You)';
  originalShift.isHighPriority = false;

  closeModals();
}

const cancelSignUp = () => {
  if (!selectedShift.value) return;
  const index = shifts.value.findIndex(s => s.id === selectedShift.value.id);
  if (index !== -1) shifts.value[index].sitter = null;
  closeModals();
}

const saveShift = () => {
  if(!raiserForm.dogName || !raiserForm.date) return; 
  
  if (isEditing.value && selectedShift.value) {
    const index = shifts.value.findIndex(s => s.id === selectedShift.value.id);
    if (index !== -1) {
      shifts.value[index] = { ...shifts.value[index], ...raiserForm };
    }
  } else {
    shifts.value.push({
      id: Date.now(),
      ...raiserForm,
      sitter: null
    });
  }
  closeModals();
}

const deleteShift = () => {
  if (selectedShift.value) {
    shifts.value = shifts.value.filter(s => s.id !== selectedShift.value.id);
  }
  closeModals();
}

const closeModals = () => {
  showSitterModal.value = false;
  showRaiserModal.value = false;
  showCancelModal.value = false;
  selectedShift.value = null;
  isEditing.value = false;
  Object.assign(raiserForm, { dogName: '', date: '', startTime: '', endTime: '', isRecurring: false, isHighPriority: false });
}
</script>

<style scoped>
:root {
  --primary-indigo: #4F46E5; 
  --primary-teal: #0D9488; 
  
  --bg-color: #F8FAFC;
  --text-main: #1E293B;
  --text-muted: #64748B;
  --border: #E2E8F0;
}

.scheduler-container {
  width: 100%; max-width: 1200px; margin: 0 auto;
  font-family: 'Inter', system-ui, -apple-system, sans-serif;
  color: var(--text-main); background: var(--bg-color); min-height: 100vh;
}

/* Header */
.header {
  background: #FFFFFF; padding: 24px; display: flex; flex-direction: column; gap: 16px;
}
@media (min-width: 768px) {
  .header { flex-direction: row; justify-content: space-between; align-items: center; }
}
.brand { display: flex; align-items: center; gap: 12px; }
.logo-icon { font-size: 2em; }
.brand h2 { margin: 0; font-size: 1.5em; font-weight: 800; color: #4F46E5; letter-spacing: -0.5px;}

.role-toggle { display: flex; align-items: center; gap: 12px; font-weight: 600; font-size: 0.95em; color: var(--text-muted); }
.role-toggle .active { color: var(--text-main); }

.toggle-switch { position: relative; display: inline-block; width: 52px; height: 28px; }
.toggle-switch input { opacity: 0; width: 0; height: 0; }
.slider {
  position: absolute; cursor: pointer; top: 0; left: 0; right: 0; bottom: 0;
  background-color: var(--border); transition: .3s; border-radius: 34px;
}
.slider:before {
  position: absolute; content: ""; height: 20px; width: 20px; left: 4px; bottom: 4px;
  background-color: white; transition: .3s; border-radius: 50%; box-shadow: 0 2px 4px rgba(0,0,0,0.2);
}
input:checked + .slider { background-color: #4F46E5; }
input:not(:checked) + .slider { background-color: #0D9488; }
input:checked + .slider:before { transform: translateX(24px); }

/* Action Areas */
.action-area { padding: 32px 24px; display: flex; flex-direction: column; gap: 16px; color: var(--text-main); }
.raiser-header { background: linear-gradient(135deg, #4F46E5, #3B82F6); color: white; }
.sitter-header { background: linear-gradient(135deg, #0D9488, #14B8A6); color: white; }
@media (min-width: 768px) { .action-area { flex-direction: row; justify-content: space-between; align-items: center; } }
.action-text h3 { margin: 0 0 8px 0; font-size: 1.5em;}
.action-text p { margin: 0; opacity: 0.9; }

.hours-chip {
  background: rgba(255,255,255,0.2); padding: 8px 16px; border-radius: 20px;
  font-size: 0.9em; font-weight: 700; backdrop-filter: blur(4px); display: inline-block;
}

.btn-action {
  background: white; color: #4F46E5; padding: 12px 24px; border-radius: 8px;
  font-weight: 700; border: none; cursor: pointer; transition: 0.2s; box-shadow: 0 4px 6px rgba(0,0,0,0.1);
}
.btn-action:hover { transform: translateY(-2px); box-shadow: 0 6px 12px rgba(0,0,0,0.15); }

/* List */
.shifts-wrapper { padding: 24px; }
.empty-state { text-align: center; color: var(--text-muted); padding: 60px 0; }
.date-header { display: flex; align-items: center; margin: 32px 0 24px 0; }
.date-text { font-weight: 700; color: #4F46E5; font-size: 1.2em; padding-right: 16px; }
.date-line { flex-grow: 1; height: 1px; background: var(--border); }

.day-shifts-grid { display: grid; grid-template-columns: 1fr; gap: 16px; }
@media (min-width: 768px) { .day-shifts-grid { grid-template-columns: repeat(auto-fill, minmax(320px, 1fr)); } }

/* Cards */
.shift-card {
  background: #FFFFFF; border-radius: 16px; padding: 20px; display: flex; flex-direction: column;
  gap: 16px; border: 1px solid transparent; box-shadow: 0 2px 4px rgba(0,0,0,0.04); transition: all 0.2s ease;
}

.shift-card.clickable { cursor: pointer; border-color: #CCFBF1; }
.shift-card.clickable:hover {
  transform: translateY(-3px); box-shadow: 0 12px 20px -8px rgba(13, 148, 136, 0.25); border-color: #0D9488;
}

/* Updated High Priority styling (Orange) */
.shift-card.urgent { border-color: #F97316; background: #FFF7ED; }
.shift-card.urgent:hover { box-shadow: 0 12px 20px -8px rgba(249, 115, 22, 0.25); border-color: #EA580C; }

.shift-card.filled { opacity: 0.7; background: #F1F5F9; border-color: var(--border); }
.shift-card.my-shift { border-color: #0D9488; opacity: 1; background: #F0FDFA; }

.shift-main { display: flex; align-items: center; gap: 16px; }
.avatar {
  width: 56px; height: 56px; background: #E0E7FF; color: #4F46E5; border-radius: 12px;
  display: flex; align-items: center; justify-content: center; font-size: 1.5em; font-weight: 800;
}
.shift-info { display: flex; flex-direction: column; gap: 4px; }
.dog-name { font-weight: 800; font-size: 1.2em; color: var(--text-main); }
.time { color: var(--text-muted); font-size: 0.95em; font-weight: 500;}

.shift-meta {
  display: flex; justify-content: space-between; align-items: center; padding-top: 16px; border-top: 1px solid var(--border);
}
.service-hours { font-size: 0.9em; font-weight: 700; color: #0D9488; background: #CCFBF1; padding: 4px 8px; border-radius: 6px; }

/* Badges */
.badge { padding: 6px 12px; border-radius: 6px; font-size: 0.75em; font-weight: 700; text-transform: uppercase; letter-spacing: 0.5px; }
.badge.needed { background: #0D9488; color: white; }
.badge.filled { background: var(--border); color: var(--text-muted); }
.badge.mine { background: #0D9488; color: white; }
.badge.recurring { background: #E2E8F0; color: var(--text-muted); display: inline-block; margin-top: 4px;}

/* Updated Urgent Badge (Orange) */
.badge.urgent-badge { background: #F97316; color: white; display: inline-block; margin-top: 4px; }

/* Modals */
.modal-overlay {
  position: fixed; top: 0; left: 0; right: 0; bottom: 0;
  background: rgba(15, 23, 42, 0.6); backdrop-filter: blur(4px); display: flex; align-items: center; justify-content: center; z-index: 100; padding: 16px;
}
.modal {
  background: #FFFFFF; width: 100%; max-width: 500px; padding: 32px; border-radius: 16px; box-shadow: 0 25px 50px -12px rgba(0,0,0,0.25);
}
.modal-header { display: flex; justify-content: space-between; align-items: center; margin-bottom: 12px; }
.modal-header h3 { margin: 0; font-size: 1.5em; color: var(--text-main); }
.close-btn { background: none; border: none; font-size: 1.5em; color: var(--text-muted); cursor: pointer; }
.modal-sub { color: var(--text-muted); font-size: 0.95em; margin-bottom: 24px; line-height: 1.5;}

.form-group { margin-bottom: 20px; }
.form-row { display: flex; gap: 16px; }
.form-row .form-group { flex: 1; }

.modern-input label { display: block; font-size: 0.9em; font-weight: 700; color: var(--text-muted); margin-bottom: 8px; }
.modern-input input {
  width: 100%; box-sizing: border-box; padding: 12px 16px; border: 1px solid var(--border); border-radius: 8px; font-size: 1em; color: var(--text-main); background: #FFFFFF;
}
.modern-input input:focus { outline: none; border-color: #4F46E5; box-shadow: 0 0 0 3px rgba(79, 70, 229, 0.15); }

/* Custom Checkboxes */
.custom-checkbox label { display: flex; align-items: center; gap: 12px; cursor: pointer; font-weight: 600;}
.custom-checkbox input { display: none; }
.checkmark { width: 24px; height: 24px; border: 2px solid var(--border); border-radius: 6px; display: inline-flex; align-items: center; justify-content: center; }

/* Normal Checkbox */
.custom-checkbox input:checked + .indigo-check { background: #4F46E5; border-color: #4F46E5; }
.custom-checkbox input:checked + .indigo-check::after { content: "✓"; color: white; font-weight: bold; }

/* Updated Urgent Checkbox (Orange) */
.urgent-checkbox .urgent-text { color: #EA580C; }
.custom-checkbox input:checked + .orange-check { background: #F97316; border-color: #F97316; }
.custom-checkbox input:checked + .orange-check::after { content: "✓"; color: white; font-weight: bold; }

.reward-box {
  background: #F0FDFA; border: 1px dashed #0D9488; border-radius: 8px; padding: 16px; display: flex; justify-content: space-between; align-items: center; margin-bottom: 24px; color: #0D9488;
}

/* Buttons */
.full-width { width: 100%; padding: 14px; border-radius: 8px; font-weight: 700; border: none; cursor: pointer; font-size: 1em; color: white;}
.btn-sitter { background: #0D9488; }
.btn-raiser { background: #4F46E5; }
.btn-danger { background: #EF4444; }
.btn-secondary { background: #E2E8F0; color: #1E293B; }
</style>