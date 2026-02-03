import bcrypt from 'bcrypt';
import jwt from 'jsonwebtoken';
import { getSupabaseAdmin } from '../config/database';
import { config } from '../config/env';
import { ConflictError, UnauthorizedError, NotFoundError } from '../utils/errors';
import { JwtPayload } from '../types/auth.types';

export class AuthService {
  async register(userData: any) {
    const supabase = getSupabaseAdmin();

    const { data: existingUser } = await supabase
      .from('users')
      .select('id')
      .or(`email.eq.${userData.email},username.eq.${userData.username}`)
      .single();

    if (existingUser) {
      throw new ConflictError('Email or username already exists');
    }

    const passwordHash = await bcrypt.hash(userData.password, 10);

    const fullName = userData.full_name || userData.fullName;
    const neighborhoodId = userData.neighborhood_id || userData.neighborhoodId;

    const { data: user, error } = await supabase
      .from('users')
      .insert({
        email: userData.email,
        username: userData.username,
        full_name: fullName,
        password_hash: passwordHash,
        phone: userData.phone,
        neighborhood_id: neighborhoodId,
        street_name: userData.street_name,
        role: 'USER',
        is_active: true,
        is_verified: false,
      })
      .select('id, email, username, full_name, role, is_verified, created_at')
      .single();

    if (error) throw error;

    await supabase.from('privacy_settings').insert({
      user_id: user.id,
    });

    await supabase.from('notification_preferences').insert({
      user_id: user.id,
    });

    const token = this.generateToken(user.id, user.email, user.role);

    return {
      user,
      token,
    };
  }

  async login(email: string, password: string) {
    const supabase = getSupabaseAdmin();

    const { data: user, error } = await supabase
      .from('users')
      .select('id, email, username, full_name, password_hash, role, is_active, is_verified, neighborhood_id')
      .eq('email', email)
      .single();

    if (error || !user) {
      throw new UnauthorizedError('Invalid email or password');
    }

    if (!user.is_active) {
      throw new UnauthorizedError('Account is inactive');
    }

    const isValidPassword = await bcrypt.compare(password, user.password_hash);

    if (!isValidPassword) {
      throw new UnauthorizedError('Invalid email or password');
    }

    await supabase
      .from('users')
      .update({ 
        last_login_at: new Date().toISOString(),
        last_login_ip: '0.0.0.0',
      })
      .eq('id', user.id);

    const token = this.generateToken(user.id, user.email, user.role);

    const { password_hash, ...userWithoutPassword } = user;

    return {
      user: userWithoutPassword,
      token,
    };
  }

  async getCurrentUser(userId: string) {
    const supabase = getSupabaseAdmin();

    const { data: user, error } = await supabase
      .from('users')
      .select(`
        id,
        email,
        username,
        full_name,
        avatar_url,
        phone,
        bio,
        role,
        is_verified,
        is_active,
        reputation_score,
        trust_level,
        neighborhood_id,
        street_name,
        created_at,
        neighborhood:neighborhoods(id, name, city)
      `)
      .eq('id', userId)
      .single();

    if (error || !user) {
      throw new NotFoundError('User');
    }

    const { data: privacy } = await supabase
      .from('privacy_settings')
      .select('*')
      .eq('user_id', userId)
      .single();

    const { data: notifications } = await supabase
      .from('notification_preferences')
      .select('*')
      .eq('user_id', userId)
      .single();

    return {
      ...user,
      privacy_settings: privacy,
      notification_preferences: notifications,
    };
  }

  async updateProfile(userId: string, updateData: any) {
    const supabase = getSupabaseAdmin();

    if (updateData.username) {
      const { data: existing } = await supabase
        .from('users')
        .select('id')
        .eq('username', updateData.username)
        .neq('id', userId)
        .single();

      if (existing) {
        throw new ConflictError('Username already taken');
      }
    }

    const { data: user, error } = await supabase
      .from('users')
      .update(updateData)
      .eq('id', userId)
      .select('id, email, username, full_name, avatar_url, phone, bio, neighborhood_id, street_name')
      .single();

    if (error) throw error;

    return user;
  }

  async updatePrivacySettings(userId: string, settings: any) {
    const supabase = getSupabaseAdmin();

    const { data, error } = await supabase
      .from('privacy_settings')
      .update(settings)
      .eq('user_id', userId)
      .select()
      .single();

    if (error) throw error;

    return data;
  }

  async updateNotificationPreferences(userId: string, preferences: any) {
    const supabase = getSupabaseAdmin();

    const { data, error } = await supabase
      .from('notification_preferences')
      .update(preferences)
      .eq('user_id', userId)
      .select()
      .single();

    if (error) throw error;

    return data;
  }

  async updateAvatar(userId: string, avatarUrl: string) {
    const supabase = getSupabaseAdmin();

    const { data, error } = await supabase
      .from('users')
      .update({ avatar_url: avatarUrl })
      .eq('id', userId)
      .select('id, avatar_url')
      .single();

    if (error) throw error;

    return data;
  }

  async submitVerification(userId: string, verificationData: any) {
    const supabase = getSupabaseAdmin();

    const { data: existing } = await supabase
      .from('user_verifications')
      .select('id, status')
      .eq('user_id', userId)
      .in('status', ['PENDING', 'APPROVED'])
      .single();

    if (existing) {
      if (existing.status === 'APPROVED') {
        throw new ConflictError('User is already verified');
      }
      throw new ConflictError('Verification request already pending');
    }

    const { data, error } = await supabase
      .from('user_verifications')
      .insert({
        user_id: userId,
        verification_type: verificationData.verification_type,
        document_url: verificationData.document_url,
        notes: verificationData.notes,
        status: 'PENDING',
      })
      .select()
      .single();

    if (error) throw error;

    return data;
  }

  async forgotPassword(email: string) {
    const supabase = getSupabaseAdmin();

    const { data: user } = await supabase
      .from('users')
      .select('id, email')
      .eq('email', email)
      .single();

    if (!user) {
      return { message: 'If the email exists, a reset link has been sent' };
    }

    const resetToken = jwt.sign(
      { userId: user.id, type: 'password_reset' },
      config.jwt.secret,
      { expiresIn: '1h' } as jwt.SignOptions
    );

    return {
      message: 'If the email exists, a reset link has been sent',
      reset_token: resetToken,
    };
  }

  async resetPassword(token: string, newPassword: string) {
    try {
      const decoded = jwt.verify(token, config.jwt.secret) as any;

      if (decoded.type !== 'password_reset') {
        throw new UnauthorizedError('Invalid reset token');
      }

      const supabase = getSupabaseAdmin();
      const passwordHash = await bcrypt.hash(newPassword, 10);

      const { error } = await supabase
        .from('users')
        .update({ password_hash: passwordHash })
        .eq('id', decoded.userId);

      if (error) throw error;

      return { message: 'Password reset successfully' };
    } catch (error) {
      throw new UnauthorizedError('Invalid or expired reset token');
    }
  }

  async verifyEmail(token: string) {
    try {
      const decoded = jwt.verify(token, config.jwt.secret) as any;

      if (decoded.type !== 'email_verification') {
        throw new UnauthorizedError('Invalid verification token');
      }

      const supabase = getSupabaseAdmin();

      const { error } = await supabase
        .from('users')
        .update({ 
          email_verified: true,
          email_verified_at: new Date().toISOString(),
        })
        .eq('id', decoded.userId);

      if (error) throw error;

      return { message: 'Email verified successfully' };
    } catch (error) {
      throw new UnauthorizedError('Invalid or expired verification token');
    }
  }

  private generateToken(userId: string, email: string, role: string): string {
    const payload: JwtPayload = {
      userId,
      email,
      role,
    };

    return jwt.sign(payload, config.jwt.secret, {
      expiresIn: config.jwt.expiresIn as string,
    } as jwt.SignOptions);
  }
}
