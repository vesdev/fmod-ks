use (import "./error.ks").*;
use (import "./system.ks").*;
use std.target.c.*;

module:

const EventDescription = @opaque_type "FMOD_STUDIO_EVENTDESCRIPTION*";
const Handle = @opaque_type "FMOD_STUDIO_EVENTINSTANCE*";

const EventInstance = newtype {
    .handle :: Handle,
    .up :: { Float32, Float32, Float32 },
    .forward :: { Float32, Float32, Float32 },
};

const Fadeout = newtype (
    | :Allow
    | :Immediate
);

# id can be a path or GUID
const get = (system :: System, id :: &str) -> EventDescription => (
    
    let mut desc :: EventDescription = @native "NULL";
    
    let result :: Result = (
        let id = C_String.from_str(id);
        @defer C_String.drop(id);
        
        @native ''FMOD_Studio_System_GetEvent(
	    	\(system.handle),
	    	\(id),
	    	\(&mut desc)
		)''
    );
    
    check(
        result,
        "event.get",
    );
    
    desc
);

const instance = (system :: System, id :: &str) -> EventInstance => (
    let description = get(system, id);
    let mut handle :: Handle = @native "NULL";
    
    let result :: Result = @native ''FMOD_Studio_EventDescription_CreateInstance(
        \(description),
        \(&mut handle)
    )'';
    
    check(
        result,
        "event.instance",
    );
    
    {
        .handle,
        .up = system.up,
        .forward = system.forward,
    }
);

const start = (instance :: EventInstance) -> EventInstance => (
    let result :: Result = @native ''FMOD_Studio_EventInstance_Start(
        \(instance.handle)
    )'';
    
    check(
        result,
        "event.start",
    );

    instance
);

const release = (instance :: EventInstance) => (
    let result :: Result = @native ''FMOD_Studio_EventInstance_Release(
        \(instance.handle)
    )'';
    
    check(
        result,
        "event.release",
    );
);

const play = (instance :: EventInstance) => (
    start(instance);
    release(instance);
);

const _stop_mode = (fadeout :: Fadeout) -> @opaque_type "FMOD_STUDIO_STOP_MODE" => (
    match fadeout with (
        | :Allow => @native "FMOD_STUDIO_STOP_ALLOWFADEOUT"
        | :Immediate => @native "FMOD_STUDIO_STOP_IMMEDIATE"
    )
);

const stop = (instance :: EventInstance, fadeout :: Fadeout) => (
    let c_mode = _stop_mode(fadeout);
    
    let result :: Result = @native ''FMOD_Studio_EventInstance_Stop(
        \(instance.handle),
        \(c_mode)
    )'';
    
    check(
        result,
        "event.stop",
    );
);

const set_volume = (instance :: EventInstance, volume :: Float32) -> EventInstance => (
    
    let result :: Result = @native ''FMOD_Studio_EventInstance_SetVolume(
        \(instance.handle),
        \(volume)
    )'';
    
    check(
        result,
        "event.set_volume",
    );

    instance
);

const set_parameter = (instance :: EventInstance, name :: &str, value :: Float32) -> EventInstance => (
    let result :: Result = (
        let name = C_String.from_str(name);
        @defer C_String.drop(name);
        
        @native ''FMOD_Studio_EventInstance_SetParameterByName(
    		\(instance.handle),
    		\(name),
    		\(value),
    		0
        )''
    );
    
    check(
        result,
        "event.set_parameter",
    );

    instance
);

const set_label = (instance :: EventInstance, name :: &str, label :: &str) -> EventInstance => (
    let result :: Result = (
        let name = C_String.from_str(name);
        let label = C_String.from_str(label);
        @defer C_String.drop(name);
        @defer C_String.drop(label);
        
        @native ''FMOD_Studio_EventInstance_SetParameterByNameWithLabel(
            \(instance.handle),
		    \(name),
		    \(label),
		    0
    	)''
    );
    
    check(
        result,
        "event.set_label",
    );

    instance
);

const set_3d = (
    instance :: EventInstance,
    position :: { Float32, Float32, Float32 },
    velocity :: { Float32, Float32, Float32 },
) -> EventInstance => (
    let { x, y, z } = position;
    let { vx, vy, vz } = velocity;
    let { fx, fy, fz } = instance.forward;
    let { ux, uy, uz } = instance.up;
    
    let mut attributes :: @opaque_type "FMOD_3D_ATTRIBUTES" = @native ''(FMOD_3D_ATTRIBUTES) {
        .position = { \(x), \(y), \(z) },
        .velocity = { \(vx), \(vy), \(vz) },
        .forward = { \(fx), \(fy), \(fz) },
        .up = { \(ux), \(uy), \(uz) },
    }'';
    
    let result :: Result = @native ''FMOD_Studio_EventInstance_Set3DAttributes(
		\(instance.handle),
		\(&mut attributes)
    )'';
    
    check(
        result,
        "event.set_3d",
    );

    instance
);

const is_stopped = (instance :: EventInstance) -> Bool => with_return (
    let mut state :: @opaque_type "FMOD_STUDIO_PLAYBACK_STATE" = @native "FMOD_STUDIO_PLAYBACK_STOPPED";
    
    let result :: Result = @native ''FMOD_Studio_EventInstance_GetPlaybackState(
        \(instance.handle),
        \(&mut state)
    )'';
    
    if @native "\(result) == FMOD_ERR_INVALID_HANDLE" then (
        return true;
    );
    
    check(
        result,
        "event.is_stopped",
    );
    
    @native "\(state) == FMOD_STUDIO_PLAYBACK_STOPPED"
);
