<?php

namespace App\Enums;

enum WorkoutType: string
{
    case Push = 'push';
    case Pull = 'pull';
    case Legs = 'legs';
    case Upper = 'upper';
    case Lower = 'lower';
    case FullBody = 'fullBody';
    case Cardio = 'cardio';
    case Rest = 'rest';
    case Custom = 'custom';
}

