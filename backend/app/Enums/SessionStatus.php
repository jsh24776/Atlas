<?php

namespace App\Enums;

enum SessionStatus: string
{
    case Pending = 'pending';
    case InProgress = 'inProgress';
    case Completed = 'completed';
    case Cancelled = 'cancelled';
}

