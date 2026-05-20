import { Injectable, Logger } from '@nestjs/common';
import * as nodemailer from 'nodemailer';

@Injectable()
export class EmailService {
  private readonly logger = new Logger(EmailService.name);
  private transporter: nodemailer.Transporter;

  constructor() {
    this.transporter = nodemailer.createTransport({
      host: process.env.SMTP_HOST || 'smtp.gmail.com',
      port: 587,
      secure: false, // true for 465, false for other ports
      auth: {
        user: process.env.EMAIL_USER,
        pass: process.env.EMAIL_PASS,
      },
    });
  }

  async sendOtpEmail(email: string, code: string, purpose: 'REGISTER' | 'RESET_PASSWORD'): Promise<boolean> {
    const purposeText = purpose === 'REGISTER' ? 'verify your registration' : 'reset your password';
    const actionText = purpose === 'REGISTER' ? 'Activate Account' : 'Reset Password';

    const htmlContent = `
      <!DOCTYPE html>
      <html>
      <head>
        <meta charset="utf-8">
        <title>Entrance Nepal Verification</title>
        <style>
          body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            background-color: #f8f9fa;
            margin: 0;
            padding: 0;
            color: #333333;
          }
          .container {
            max-width: 600px;
            margin: 30px auto;
            background: #ffffff;
            border-radius: 8px;
            overflow: hidden;
            box-shadow: 0 4px 10px rgba(0, 0, 0, 0.05);
            border: 1px solid #e9ecef;
          }
          .header {
            background-color: #C0392B;
            padding: 30px;
            text-align: center;
            color: #ffffff;
          }
          .header svg {
            width: 50px;
            height: 50px;
            fill: #ffffff;
            margin-bottom: 10px;
          }
          .header h1 {
            margin: 0;
            font-size: 26px;
            font-weight: 700;
            letter-spacing: 0.5px;
          }
          .content {
            padding: 40px 30px;
            text-align: center;
          }
          .content p {
            font-size: 16px;
            line-height: 1.6;
            color: #4a5568;
            margin-bottom: 25px;
          }
          .otp-card {
            background: #f7fafc;
            border: 2px dashed #cbd5e0;
            padding: 20px;
            border-radius: 8px;
            display: inline-block;
            margin-bottom: 25px;
          }
          .otp-code {
            font-size: 38px;
            font-weight: 800;
            letter-spacing: 6px;
            color: #1a1a2e;
            margin: 0;
          }
          .timer-alert {
            font-size: 14px;
            color: #e53e3e;
            font-weight: 600;
            margin-bottom: 10px;
          }
          .footer {
            background: #1a1a2e;
            color: #a0aec0;
            padding: 20px;
            text-align: center;
            font-size: 12px;
            line-height: 1.5;
          }
          .footer a {
            color: #ffffff;
            text-decoration: none;
            font-weight: bold;
          }
        </style>
      </head>
      <body>
        <div class="container">
          <div class="header">
            <!-- Mountain SVG inline -->
            <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">
              <path d="M14 6l-3.75 5 2.85 3.8-1.6 1.2L7.75 11 2 18h20L14 6zm-8 8.5L8.5 11l2.5 3.5H6z"/>
            </svg>
            <h1>Entrance Nepal</h1>
            <div style="font-size: 14px; opacity: 0.9; margin-top: 5px;">Your Gateway to Engineering Excellence</div>
          </div>
          <div class="content">
            <p>Hello,</p>
            <p>Thank you for choosing Entrance Nepal. Please use the following 6-digit verification code to <strong>${purposeText}</strong>:</p>
            
            <div class="otp-card">
              <div class="otp-code">${code}</div>
            </div>

            <div class="timer-alert">This code expires in 10 minutes</div>
            <p style="font-size: 13px; color: #718096; margin-top: 0;">If you didn't request this code, you can safely ignore this email.</p>
          </div>
          <div class="footer">
            <div>Nepal's #1 Engineering Entrance Platform</div>
            <div style="margin-top: 5px;">&copy; ${new Date().getFullYear()} <a href="https://entrancenepal.com" target="_blank">entrancenepal.com</a>. All rights reserved.</div>
          </div>
        </div>
      </body>
      </html>
    `;

    try {
      await this.transporter.sendMail({
        from: `"Entrance Nepal" <${process.env.EMAIL_USER}>`,
        to: email,
        subject: `[Entrance Nepal] ${code} is your code for ${actionText}`,
        html: htmlContent,
      });
      this.logger.log(`OTP Email successfully sent to ${email}`);
      return true;
    } catch (error) {
      this.logger.error(`Failed to send email to ${email}`, error.stack);
      return false;
    }
  }
}
