import '../models/exercise.dart';

const sampleExercises = [
  Exercise(
    id: 'chest-001',
    name: 'Push-Up',
    category: 'Chest',
    difficulty: 'Beginner',
    description:
        'A bodyweight exercise that builds pressing strength and stability.',
    targetMuscles: ['Chest', 'Triceps', 'Shoulders'],
    instructions: [
      'Start in a high plank with your hands slightly wider than your shoulders.',
      'Keep your body in a straight line and brace your core.',
      'Bend your elbows to lower your chest toward the floor.',
      'Press through your hands to return to the starting position.',
    ],
  ),
  Exercise(
    id: 'custom-001',
    name: 'Incline Push-Up',
    category: 'Chest',
    difficulty: 'Beginner',
    description: 'A beginner push-up with hands on a raised surface.',
    targetMuscles: ['Chest', 'Triceps', 'Shoulders'],
    instructions: [
      'Place your hands on a bench or sturdy table.',
      'Keep your body in a straight line.',
      'Bend your elbows, then push back.',
      'Press through your hands to return to the starting position.',
    ],
  ),

  Exercise(
    id: 'chest-002',
    name: 'Dumbbell Bench Press',
    category: 'Chest',
    difficulty: 'Intermediate',
    description:
        'A controlled dumbbell press for developing chest strength and range of motion.',
    targetMuscles: ['Chest', 'Triceps', 'Front shoulders'],
    instructions: [
      'Lie on a flat bench with a dumbbell in each hand.',
      'Hold the weights over your chest with your palms facing forward.',
      'Lower the dumbbells slowly until your elbows are just below the bench.',
      'Press the weights back up without locking your elbows.',
    ],
  ),
  Exercise(
    id: 'back-001',
    name: 'Bent-Over Row',
    category: 'Back',
    difficulty: 'Intermediate',
    description:
        'A free-weight pulling movement that strengthens the upper and middle back.',
    targetMuscles: ['Upper back', 'Lats', 'Biceps'],
    instructions: [
      'Stand with feet hip-width apart and hold a dumbbell in each hand.',
      'Hinge at your hips and keep your back flat.',
      'Pull the weights toward your lower ribs while keeping your elbows close.',
      'Lower the weights with control to complete the repetition.',
    ],
  ),
  Exercise(
    id: 'back-002',
    name: 'Lat Pulldown',
    category: 'Back',
    difficulty: 'Beginner',
    description:
        'A machine-based vertical pull that focuses on the broad back muscles.',
    targetMuscles: ['Lats', 'Upper back', 'Biceps'],
    instructions: [
      'Sit at the machine and secure your thighs beneath the pads.',
      'Grip the bar slightly wider than shoulder-width.',
      'Pull the bar toward your upper chest while keeping your torso steady.',
      'Slowly extend your arms to return the bar to the starting position.',
    ],
  ),
  Exercise(
    id: 'legs-001',
    name: 'Bodyweight Squat',
    category: 'Legs',
    difficulty: 'Beginner',
    description:
        'A foundational lower-body movement using your body weight for resistance.',
    targetMuscles: ['Quadriceps', 'Glutes', 'Hamstrings'],
    instructions: [
      'Stand with feet around shoulder-width apart and toes slightly outward.',
      'Brace your core and push your hips back as you bend your knees.',
      'Lower to a comfortable depth while keeping your heels on the floor.',
      'Drive through your feet to stand tall again.',
    ],
  ),
  Exercise(
    id: 'legs-002',
    name: 'Dumbbell Romanian Deadlift',
    category: 'Legs',
    difficulty: 'Intermediate',
    description:
        'A hip-hinge exercise that builds strength through the back of the legs.',
    targetMuscles: ['Hamstrings', 'Glutes', 'Lower back'],
    instructions: [
      'Stand tall with a dumbbell in each hand in front of your thighs.',
      'Soften your knees and push your hips back while keeping your back neutral.',
      'Lower the weights along your legs until you feel a stretch in your hamstrings.',
      'Drive your hips forward to return to standing.',
    ],
  ),
  Exercise(
    id: 'arms-001',
    name: 'Dumbbell Bicep Curl',
    category: 'Arms',
    difficulty: 'Beginner',
    description:
        'An isolation exercise for building arm strength with dumbbells.',
    targetMuscles: ['Biceps', 'Forearms'],
    instructions: [
      'Stand tall holding a dumbbell in each hand with arms by your sides.',
      'Keep your elbows close to your body.',
      'Curl the weights toward your shoulders without swinging.',
      'Lower the weights slowly to the starting position.',
    ],
  ),
  Exercise(
    id: 'arms-002',
    name: 'Triceps Dip',
    category: 'Arms',
    difficulty: 'Intermediate',
    description:
        'A bodyweight pushing exercise that emphasizes the muscles at the back of the arms.',
    targetMuscles: ['Triceps', 'Chest', 'Shoulders'],
    instructions: [
      'Place your hands on a stable bench with fingers facing forward.',
      'Walk your feet forward and support your weight with your arms.',
      'Bend your elbows to lower your body a short distance.',
      'Press through your hands to return to the top.',
    ],
  ),
  Exercise(
    id: 'shoulders-001',
    name: 'Dumbbell Shoulder Press',
    category: 'Shoulders',
    difficulty: 'Intermediate',
    description:
        'An overhead pressing movement for shoulder and upper-body strength.',
    targetMuscles: ['Shoulders', 'Triceps'],
    instructions: [
      'Sit or stand with a dumbbell in each hand at shoulder height.',
      'Brace your core and keep your wrists stacked over your elbows.',
      'Press the dumbbells overhead until your arms are nearly straight.',
      'Lower the weights slowly back to shoulder height.',
    ],
  ),
  Exercise(
    id: 'shoulders-002',
    name: 'Lateral Raise',
    category: 'Shoulders',
    difficulty: 'Beginner',
    description:
        'A light dumbbell movement that targets the sides of the shoulders.',
    targetMuscles: ['Side shoulders', 'Upper trapezius'],
    instructions: [
      'Stand with a light dumbbell in each hand by your sides.',
      'Keep a slight bend in your elbows and brace your core.',
      'Raise your arms out to the sides until they reach shoulder height.',
      'Lower the dumbbells slowly without swinging.',
    ],
  ),
  Exercise(
    id: 'core-001',
    name: 'Forearm Plank',
    category: 'Core',
    difficulty: 'Beginner',
    description:
        'A static bodyweight hold that trains core stability and control.',
    targetMuscles: ['Abdominals', 'Obliques', 'Shoulders'],
    instructions: [
      'Place your forearms on the floor with elbows below your shoulders.',
      'Step your feet back and form a straight line from head to heels.',
      'Tighten your abdomen and glutes while breathing steadily.',
      'Hold with good form, then lower your knees to finish.',
    ],
  ),
  Exercise(
    id: 'core-002',
    name: 'Dead Bug',
    category: 'Core',
    difficulty: 'Beginner',
    description:
        'A floor exercise that teaches core control while moving opposite limbs.',
    targetMuscles: ['Abdominals', 'Deep core'],
    instructions: [
      'Lie on your back with arms reaching upward and knees bent over your hips.',
      'Gently press your lower back toward the floor.',
      'Slowly extend one arm and the opposite leg without arching your back.',
      'Return to the start and repeat on the other side.',
    ],
  ),
];
