import {Request, Response, NextFunction} from 'express';
import jwt from 'jsonwebtoken';
import { config } from '../config';

export interface AuthRequest extends Request {
    user?:{
        sub:string;
        email:string;
        role:string;
        status:string;
    };

}

export const authenticateJWT = (req: AuthRequest, res: Response, next: NextFunction): void => {
    const authHeader=req.headers.authorization;
    if(!authHeader?.startsWith('Bearer ')){
        res.status(401).json({error:'No autenticado. Token JWT requerido.'});
        return;
    }
    
    const token = authHeader.split(' ')[1];
    try{
        const payload = jwt.verify(token, config.jwtSecret)as AuthRequest['user'];
        req.user=payload;
        next();

    } catch {
        res.status(401).json({error:'Token JWT inválido.'});
    }
};

export  const requireVerifiedRescuer = (req: AuthRequest, res: Response, next: NextFunction): void => {
    if(!req.user){
        res.status(403).json({error: 'Acceso denegado: Se requiere rol de Rescatista o Fundación.'});
        return;
    }

    if (req.user.role !== 'RESCATISTA' && req.user.role !== 'FUNDACION') {
        res.status(403).json({
            error: 'Acceso denegado: Se requiere rol de Rescatista o Fundación.',
        });
        return;
    }

    if (req.user.status !== 'ACTIVO'){
        res.status(403).json({
            error: 'Cuenta en estado PENDIENTE DE VERIFICACIÓN. No puede acceder al panel de rescate hasta ser verificada ',
            status: req.user.status,
        });
        return;
    }

    next();
}