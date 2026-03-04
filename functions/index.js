const functions = require('firebase-functions');
const admin = require('firebase-admin');
const OpenAI = require('openai');

admin.initializeApp();

const openai = new OpenAI({
  apiKey: functions.config().openai.key,
});

// Cloud Function para resumir notas
exports.summarizeNote = functions.https.onCall(async (data, context) => {
  // Verificar autenticación
  if (!context.auth) {
    throw new functions.https.HttpsError(
      'unauthenticated',
      'Debes iniciar sesión para usar esta función'
    );
  }

  const { content } = data;
  
  if (!content || content.length < 50) {
    return { summary: content };
  }

  try {
    const completion = await openai.chat.completions.create({
      model: 'gpt-3.5-turbo',
      messages: [
        {
          role: 'system',
          content: 'Resume el siguiente texto de manera concisa en 2-3 oraciones:'
        },
        { role: 'user', content: content }
      ],
      max_tokens: 150,
    });

    const summary = completion.choices[0].message.content;
    
    return { summary };
  } catch (error) {
    console.error('Error calling OpenAI:', error);
    throw new functions.https.HttpsError('internal', 'Error al generar resumen');
  }
});

// Cloud Function para enviar recordatorios
exports.sendReminderNotifications = functions.pubsub
  .schedule('every 1 minutes')
  .onRun(async (context) => {
    const now = admin.firestore.Timestamp.now();
    const oneMinuteLater = new Date(now.toDate().getTime() + 60000);
    
    // Buscar notas con recordatorios en el próximo minuto
    const snapshot = await admin.firestore()
      .collectionGroup('notes')
      .where('reminder', '>=', now)
      .where('reminder', '<=', oneMinuteLater)
      .get();

    const notifications = [];

    snapshot.forEach(doc => {
      const note = doc.data();
      const userId = doc.ref.path.split('/')[1];
      
      // Crear notificación push
      const payload = {
        notification: {
          title: 'Recordatorio de Nota',
          body: note.title,
        },
        data: {
          noteId: doc.id,
          userId: userId,
        },
      };
      
      notifications.push(
        admin.messaging().sendToTopic(`user_${userId}`, payload)
      );
    });

    await Promise.all(notifications);
    console.log(`Enviadas ${notifications.length} notificaciones`);
  });

// Cloud Function para limpiar notas antiguas
exports.cleanupOldNotes = functions.pubsub
  .schedule('every 24 hours')
  .onRun(async (context) => {
    const thirtyDaysAgo = new Date();
    thirtyDaysAgo.setDate(thirtyDaysAgo.getDate() - 30);
    
    const oldNotesSnapshot = await admin.firestore()
      .collectionGroup('notes')
      .where('createdAt', '<', thirtyDaysAgo)
      .where('isArchived', '==', true)
      .get();

    const batch = admin.firestore().batch();
    
    oldNotesSnapshot.forEach(doc => {
      batch.delete(doc.ref);
    });
    
    await batch.commit();
    console.log(`Eliminadas ${oldNotesSnapshot.size} notas antiguas`);
  });