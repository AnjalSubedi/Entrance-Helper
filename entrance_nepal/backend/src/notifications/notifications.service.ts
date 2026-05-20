import { Injectable, InternalServerErrorException } from '@nestjs/common';
import * as admin from 'firebase-admin';
import { SupabaseService } from '../database/supabase.service';

@Injectable()
export class NotificationsService {
  private fcmInitialized = false;

  constructor(private readonly supabaseService: SupabaseService) {
    this.initializeFirebase();
  }

  private initializeFirebase() {
    try {
      const serviceAccountStr = process.env.FIREBASE_SERVICE_ACCOUNT;
      if (serviceAccountStr) {
        const serviceAccount = JSON.parse(serviceAccountStr);
        admin.initializeApp({
          credential: admin.credential.cert(serviceAccount),
        });
        this.fcmInitialized = true;
      }
    } catch (e) {
      // Graceful degradation if firebase account is not set up during development
      console.warn('Firebase Messaging Admin SDK could not be initialized. Check FIREBASE_SERVICE_ACCOUNT env.');
    }
  }

  private getClient() {
    return this.supabaseService.getClient();
  }

  async registerToken(userId: string, token: string) {
    const { error } = await this.getClient()
      .from('users')
      .update({ fcm_token: token })
      .eq('id', userId);

    if (error) {
      throw new InternalServerErrorException('Failed to register push notification token');
    }

    return { message: 'FCM Token registered successfully' };
  }

  async sendPushNotification(token: string, title: string, body: string, data: Record<string, string> = {}) {
    if (!this.fcmInitialized) {
      console.log(`[FCM-Mock] Send to Token: ${token} | Title: ${title} | Body: ${body}`);
      return;
    }

    try {
      await admin.messaging().send({
        token,
        notification: { title, body },
        data,
      });
    } catch (e) {
      console.error('Failed to send FCM push notification', e);
    }
  }

  async sendMulticastNotification(tokens: string[], title: string, body: string, data: Record<string, string> = {}) {
    if (!this.fcmInitialized) {
      console.log(`[FCM-Mock-Multicast] Send to ${tokens.length} tokens | Title: ${title}`);
      return;
    }

    if (tokens.length === 0) return;

    try {
      await admin.messaging().sendEachForMulticast({
        tokens,
        notification: { title, body },
        data,
      });
    } catch (e) {
      console.error('Failed to send multicast FCM notifications', e);
    }
  }
}
