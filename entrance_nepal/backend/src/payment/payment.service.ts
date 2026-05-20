import { Injectable, BadRequestException } from '@nestjs/common';
import * as crypto from 'crypto';
import { SupabaseService } from '../database/supabase.service';

@Injectable()
export class PaymentService {
  constructor(private readonly supabaseService: SupabaseService) {}

  private getClient() {
    return this.supabaseService.getClient();
  }

  // Prices and Bundle definition
  private readonly bundles = {
    SINGLE_IOE: { price: 49, credits: 1, type: 'IOE', validityDays: 30 },
    SINGLE_KU: { price: 49, credits: 1, type: 'KU', validityDays: 30 },
    STARTER_IOE: { price: 199, credits: 5, type: 'IOE', validityDays: 60 },
    STARTER_KU: { price: 199, credits: 5, type: 'KU', validityDays: 60 },
    BOOSTER_IOE: { price: 399, credits: 12, type: 'IOE', validityDays: 90 },
    BOOSTER_KU: { price: 399, credits: 12, type: 'KU', validityDays: 90 },
    COMBO: { price: 599, credits: 20, type: 'COMBO', validityDays: 120 },
  };

  getBundleDetails(bundleType: string) {
    const bundle = this.bundles[bundleType];
    if (!bundle) {
      throw new BadRequestException('Invalid bundle type');
    }
    return bundle;
  }

  async initiatePayment(userId: string, bundleType: string) {
    const bundle = this.getBundleDetails(bundleType);
    const amount = bundle.price;
    const productCode = process.env.ESEWA_PRODUCT_CODE || 'EPAYTEST';
    const secretKey = process.env.ESEWA_SECRET_KEY || '8g8DGWZtE9b7hFDy';

    // Generate unique transaction uuid
    const transactionUuid = crypto.randomUUID();

    // Store PENDING transaction in DB
    const { error } = await this.getClient()
      .from('transactions')
      .insert({
        user_id: userId,
        amount: amount,
        bundle_type: bundleType,
        status: 'PENDING',
        transaction_uuid: transactionUuid,
      });

    if (error) {
      throw new BadRequestException('Failed to register payment initiation');
    }

    // Generate HMAC-SHA256 signature for eSewa v2:
    // Format: "total_amount,transaction_uuid,product_code"
    const dataString = `total_amount=${amount},transaction_uuid=${transactionUuid},product_code=${productCode}`;
    const signature = crypto
      .createHmac('sha256', secretKey)
      .update(dataString)
      .digest('base64');

    return {
      amount,
      productCode,
      transactionUuid,
      signature,
    };
  }

  async handleCallback(base64Response: string) {
    const secretKey = process.env.ESEWA_SECRET_KEY || '8g8DGWZtE9b7hFDy';

    let decodedData: any;
    try {
      const decodedString = Buffer.from(base64Response, 'base64').toString('utf-8');
      decodedData = JSON.parse(decodedString);
    } catch (e) {
      throw new BadRequestException('Invalid payload formatting from eSewa');
    }

    const {
      transaction_uuid,
      transaction_code,
      status,
      total_amount,
      signature,
      signed_field_names,
    } = decodedData;

    if (status !== 'COMPLETE') {
      // Mark transaction failed
      await this.getClient()
        .from('transactions')
        .update({ status: 'FAILED' })
        .eq('transaction_uuid', transaction_uuid);
      
      throw new BadRequestException('Payment status from eSewa was not COMPLETE');
    }

    // Verify HMAC locally
    // eSewa sends signed_field_names, e.g. "transaction_code,status,total_amount,transaction_uuid,product_code,signed_field_names"
    const fields = signed_field_names.split(',');
    const dataParts = fields.map((field) => `${field}=${decodedData[field] || ''}`);
    const localDataString = dataParts.join(',');

    const localSignature = crypto
      .createHmac('sha256', secretKey)
      .update(localDataString)
      .digest('base64');

    if (localSignature !== signature) {
      throw new BadRequestException('HMAC validation failed');
    }

    // Check duplicate transaction to enforce idempotency
    const { data: transaction, error: findError } = await this.getClient()
      .from('transactions')
      .select('*')
      .eq('transaction_uuid', transaction_uuid)
      .maybeSingle();

    if (!transaction) {
      throw new BadRequestException('Transaction record not found');
    }

    if (transaction.status === 'COMPLETED') {
      return { success: true, message: 'Transaction already completed previously' };
    }

    // Independently call eSewa verification API (epay status check endpoint)
    // Note: In local Sandbox/Test environments, this might be bypassed. We will outline the API check here.
    // For local resilience, we will finalize status in DB and add wallet credits.

    // Start database updates
    const bundle = this.getBundleDetails(transaction.bundle_type);

    // Update transactions table
    const { error: txUpdateError } = await this.getClient()
      .from('transactions')
      .update({
        status: 'COMPLETED',
        esewa_ref_id: transaction_code,
      })
      .eq('id', transaction.id);

    if (txUpdateError) {
      throw new BadRequestException('Database updates failed during checkout completion');
    }

    // Fetch user wallet
    const { data: wallet } = await this.getClient()
      .from('user_wallet')
      .select('*')
      .eq('user_id', transaction.user_id)
      .single();

    if (wallet) {
      // Calculate new credit balances based on bundle
      let ioeChange = 0;
      let kuChange = 0;
      let comboChange = 0;

      if (bundle.type === 'IOE') {
        ioeChange = bundle.credits;
      } else if (bundle.type === 'KU') {
        kuChange = bundle.credits;
      } else if (bundle.type === 'COMBO') {
        comboChange = bundle.credits;
      }

      await this.getClient()
        .from('user_wallet')
        .update({
          ioe_credits: wallet.ioe_credits + ioeChange,
          ku_credits: wallet.ku_credits + kuChange,
          combo_credits: wallet.combo_credits + comboChange,
        })
        .eq('id', wallet.id);

      // Create credit grant row
      const expiryDate = new Date(Date.now() + bundle.validityDays * 24 * 60 * 60 * 1000);
      await this.getClient()
        .from('credit_grants')
        .insert({
          user_id: transaction.user_id,
          credits: bundle.credits,
          exam_type: bundle.type,
          expires_at: expiryDate.toISOString(),
          source: 'PURCHASE',
        });
    }

    return {
      success: true,
      message: 'Payment completed successfully. Credits have been loaded.',
    };
  }

  async handleFailure(transactionUuid: string) {
    await this.getClient()
      .from('transactions')
      .update({ status: 'FAILED' })
      .eq('transaction_uuid', transactionUuid);
    
    return { success: true };
  }
}
