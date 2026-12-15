--
-- PostgreSQL database dump
--

\restrict a201exec

-- Dumped from database version 17.11
-- Dumped by pg_dump version 17.11

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: anomaly_event; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.anomaly_event (
    id bigint NOT NULL,
    equipment_id character varying(50) NOT NULL,
    external_id character varying(64) NOT NULL,
    level character varying(10) NOT NULL,
    source character varying(10) NOT NULL,
    detail jsonb,
    disposition character varying(20) NOT NULL,
    detected_at timestamp with time zone NOT NULL,
    received_at timestamp with time zone NOT NULL,
    cleared_at timestamp with time zone,
    CONSTRAINT anomaly_event_disposition_check CHECK (((disposition)::text = ANY ((ARRAY['TASK_CREATED'::character varying, 'EQUIPMENT_BUSY'::character varying, 'NO_TASK'::character varying, 'SUPPRESSED'::character varying])::text[]))),
    CONSTRAINT anomaly_event_level_check CHECK (((level)::text = ANY ((ARRAY['NORMAL'::character varying, 'WARNING'::character varying, 'CRITICAL'::character varying])::text[]))),
    CONSTRAINT anomaly_event_source_check CHECK (((source)::text = ANY ((ARRAY['REAL'::character varying, 'MOCK'::character varying, 'SIM'::character varying])::text[])))
);


--
-- Name: anomaly_event_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.anomaly_event ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.anomaly_event_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: app_user; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.app_user (
    id bigint NOT NULL,
    gitlab_username character varying(255) NOT NULL,
    gitlab_user_id bigint,
    display_name character varying(50) NOT NULL,
    role character varying(20) NOT NULL,
    enabled boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone NOT NULL,
    CONSTRAINT app_user_gitlab_username_check CHECK (((gitlab_username)::text = lower((gitlab_username)::text))),
    CONSTRAINT app_user_role_check CHECK (((role)::text = ANY ((ARRAY['OPERATOR'::character varying, 'ADMIN'::character varying])::text[])))
);


--
-- Name: app_user_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.app_user ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.app_user_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: equipment; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.equipment (
    id character varying(50) NOT NULL,
    name character varying(100) NOT NULL,
    location character varying(100),
    active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone NOT NULL
);


--
-- Name: equipment_target; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.equipment_target (
    equipment_id character varying(50) NOT NULL,
    target_id character varying(50) NOT NULL,
    target_type character varying(20) NOT NULL,
    description character varying(100),
    CONSTRAINT equipment_target_target_type_check CHECK (((target_type)::text = ANY ((ARRAY['BOLT'::character varying, 'NUT'::character varying, 'SWITCH'::character varying])::text[])))
);


--
-- Name: flyway_schema_history; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.flyway_schema_history (
    installed_rank integer NOT NULL,
    version character varying(50),
    description character varying(200) NOT NULL,
    type character varying(20) NOT NULL,
    script character varying(1000) NOT NULL,
    checksum integer,
    installed_by character varying(100) NOT NULL,
    installed_on timestamp without time zone DEFAULT now() NOT NULL,
    execution_time integer NOT NULL,
    success boolean NOT NULL
);


--
-- Name: operator_action; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.operator_action (
    id bigint NOT NULL,
    task_id bigint NOT NULL,
    action character varying(20) NOT NULL,
    result character varying(20) NOT NULL,
    order_id character varying(30),
    reject_reason character varying(30),
    requested_at timestamp with time zone NOT NULL,
    responded_at timestamp with time zone,
    source character varying(20) NOT NULL,
    user_id bigint,
    CONSTRAINT operator_action_action_check CHECK (((action)::text = ANY ((ARRAY['STOP'::character varying, 'RESUME'::character varying, 'ABORT'::character varying])::text[]))),
    CONSTRAINT operator_action_result_check CHECK (((result)::text = ANY ((ARRAY['PENDING'::character varying, 'ACCEPTED'::character varying, 'REJECTED'::character varying, 'NO_ACK'::character varying, 'NOT_SENT'::character varying])::text[]))),
    CONSTRAINT operator_action_source_check CHECK (((source)::text = ANY ((ARRAY['OPERATOR'::character varying, 'SERVER'::character varying])::text[]))),
    CONSTRAINT operator_action_user_check CHECK ((((source)::text = 'OPERATOR'::text) OR (user_id IS NULL)))
);


--
-- Name: operator_action_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.operator_action ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.operator_action_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: received_robot_event; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.received_robot_event (
    event_id character varying(64) NOT NULL,
    robot_id character varying(30) NOT NULL,
    order_id character varying(30),
    type character varying(30) NOT NULL,
    received_at timestamp with time zone NOT NULL,
    held_payload text,
    CONSTRAINT received_robot_event_type_check CHECK (((type)::text = ANY ((ARRAY['STEP_STARTED'::character varying, 'STEP_FINISHED'::character varying, 'ORDER_FINISHED'::character varying, 'INSPECTION_RESULT'::character varying, 'BIT_CHANGE_RESULT'::character varying, 'FASTEN_RESULT'::character varying, 'FAULT'::character varying, 'STOP_ENTERED'::character varying, 'STOP_CLEARED'::character varying])::text[])))
);


--
-- Name: robot_event; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.robot_event (
    id bigint NOT NULL,
    robot_id character varying(30) NOT NULL,
    task_id bigint,
    type character varying(20) NOT NULL,
    detail character varying(500),
    occurred_at timestamp with time zone NOT NULL,
    received_at timestamp with time zone NOT NULL,
    CONSTRAINT robot_event_type_check CHECK (((type)::text = ANY ((ARRAY['CONNECTED'::character varying, 'DISCONNECTED'::character varying, 'STOP_ENTERED'::character varying, 'STOP_CLEARED'::character varying, 'FAULT'::character varying])::text[])))
);


--
-- Name: robot_event_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.robot_event ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.robot_event_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: task; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.task (
    id bigint NOT NULL,
    robot_id character varying(30) NOT NULL,
    equipment_id character varying(50) NOT NULL,
    anomaly_event_id bigint,
    status character varying(20) NOT NULL,
    halt_reason character varying(30),
    created_at timestamp with time zone NOT NULL,
    started_at timestamp with time zone,
    finished_at timestamp with time zone,
    version bigint DEFAULT 0 NOT NULL,
    inspection_verdict character varying(20),
    review_passed boolean,
    review_note character varying(500),
    reviewed_at timestamp with time zone,
    inspection_resolved_at timestamp with time zone,
    inspection_note character varying(500),
    reviewed_by bigint,
    inspection_resolved_by bigint,
    approval_required boolean DEFAULT false NOT NULL,
    server_stage character varying(20),
    server_stage_started_at timestamp with time zone,
    approval_approved boolean,
    approval_note character varying(500),
    approval_decided_at timestamp with time zone,
    approval_decided_by bigint,
    CONSTRAINT task_approval_check CHECK ((((approval_approved IS NULL) AND (approval_note IS NULL) AND (approval_decided_at IS NULL) AND (approval_decided_by IS NULL)) OR ((approval_approved IS NOT NULL) AND (approval_decided_at IS NOT NULL) AND approval_required AND (server_stage IS NULL)))),
    CONSTRAINT task_halt_reason_check CHECK (((halt_reason)::text = ANY ((ARRAY['NAV_FAILED'::character varying, 'DOCK_FAILED'::character varying, 'UNDOCK_FAILED'::character varying, 'BIT_CHANGE_FAILED'::character varying, 'INSPECT_FAILED'::character varying, 'FASTEN_FAILED'::character varying, 'NG_EQUIPMENT_RUNNING'::character varying, 'DEVICE_FAULT'::character varying, 'INTERNAL_ERROR'::character varying, 'ORDER_REJECTED'::character varying, 'NO_RESPONSE'::character varying, 'BOLT_CHECK_FAILED'::character varying, 'STOP_REQUESTED'::character varying, 'LINK_LOST'::character varying, 'ROBOT_STOP'::character varying])::text[]))),
    CONSTRAINT task_inspection_resolution_check CHECK ((((inspection_resolved_at IS NULL) AND (inspection_note IS NULL)) OR ((inspection_resolved_at IS NOT NULL) AND ((status)::text = 'ESCALATED'::text)))),
    CONSTRAINT task_inspection_resolved_by_check CHECK (((inspection_resolved_by IS NULL) OR (inspection_resolved_at IS NOT NULL))),
    CONSTRAINT task_inspection_verdict_check CHECK (((inspection_verdict)::text = ANY ((ARRAY['LOOSE'::character varying, 'NO_ISSUE'::character varying, 'UNDETERMINED'::character varying])::text[]))),
    CONSTRAINT task_review_check CHECK ((((review_passed IS NULL) AND (review_note IS NULL) AND (reviewed_at IS NULL)) OR ((review_passed IS NOT NULL) AND (reviewed_at IS NOT NULL) AND ((status)::text = 'COMPLETED'::text)))),
    CONSTRAINT task_reviewed_by_check CHECK (((reviewed_by IS NULL) OR (reviewed_at IS NOT NULL))),
    CONSTRAINT task_server_stage_check CHECK (((server_stage)::text = 'APPROVAL'::text)),
    CONSTRAINT task_server_stage_started_check CHECK (((server_stage IS NULL) = (server_stage_started_at IS NULL))),
    CONSTRAINT task_server_stage_status_check CHECK (((server_stage IS NULL) OR ((status)::text = ANY ((ARRAY['RUNNING'::character varying, 'HALTED'::character varying])::text[])))),
    CONSTRAINT task_status_check CHECK (((status)::text = ANY ((ARRAY['PENDING'::character varying, 'RUNNING'::character varying, 'HALTED'::character varying, 'COMPLETED'::character varying, 'ABORTED'::character varying, 'DISMISSED'::character varying, 'ESCALATED'::character varying])::text[])))
);


--
-- Name: task_bolt; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.task_bolt (
    id bigint NOT NULL,
    task_id bigint NOT NULL,
    bolt_id character varying(50) NOT NULL,
    registered boolean NOT NULL,
    bit_id character varying(20),
    torque_mark character varying(20),
    robot_verdict character varying(20),
    evidence_url character varying(300),
    inspected_at timestamp with time zone,
    fasten_result character varying(10),
    revolutions real,
    stop_reason character varying(30),
    fastened_at timestamp with time zone,
    recheck_verdict character varying(20),
    CONSTRAINT task_bolt_fasten_result_check CHECK (((fasten_result)::text = ANY ((ARRAY['OK'::character varying, 'NG'::character varying])::text[]))),
    CONSTRAINT task_bolt_recheck_verdict_check CHECK (((recheck_verdict)::text = ANY ((ARRAY['OK'::character varying, 'LOOSE_SUSPECTED'::character varying, 'UNKNOWN'::character varying])::text[]))),
    CONSTRAINT task_bolt_robot_verdict_check CHECK (((robot_verdict)::text = ANY ((ARRAY['OK'::character varying, 'LOOSE_SUSPECTED'::character varying, 'UNKNOWN'::character varying])::text[]))),
    CONSTRAINT task_bolt_torque_mark_check CHECK (((torque_mark)::text = ANY ((ARRAY['ALIGNED'::character varying, 'MISALIGNED'::character varying, 'NOT_VISIBLE'::character varying])::text[])))
);


--
-- Name: task_bolt_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.task_bolt ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.task_bolt_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: task_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.task ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.task_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: task_intervention; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.task_intervention (
    id bigint NOT NULL,
    task_id bigint NOT NULL,
    phase character varying(10) NOT NULL,
    step_seq integer,
    type character varying(30) NOT NULL,
    note character varying(500),
    recorded_at timestamp with time zone NOT NULL,
    recorded_by bigint,
    CONSTRAINT task_intervention_phase_check CHECK (((phase)::text = ANY ((ARRAY['BEFORE'::character varying, 'STEP'::character varying, 'AFTER'::character varying])::text[]))),
    CONSTRAINT task_intervention_step_check CHECK ((((phase)::text = 'STEP'::text) = (step_seq IS NOT NULL))),
    CONSTRAINT task_intervention_type_check CHECK (((type)::text = ANY ((ARRAY['ROBOT_MOVED'::character varying, 'TOOL_FITTED'::character varying, 'EQUIPMENT_OPERATED'::character varying, 'FASTENER_TOUCHED'::character varying, 'OTHER'::character varying])::text[])))
);


--
-- Name: task_intervention_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.task_intervention ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.task_intervention_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: task_order; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.task_order (
    id bigint NOT NULL,
    task_id bigint NOT NULL,
    order_id character varying(30) NOT NULL,
    order_type character varying(20) NOT NULL,
    first_step_seq integer NOT NULL,
    last_step_seq integer NOT NULL,
    status character varying(20) NOT NULL,
    reject_reason character varying(30),
    failure_code character varying(30),
    sent_at timestamp with time zone NOT NULL,
    accepted_at timestamp with time zone,
    finished_at timestamp with time zone,
    CONSTRAINT task_order_failure_code_check CHECK (((failure_code)::text = ANY ((ARRAY['NAV_FAILED'::character varying, 'DOCK_FAILED'::character varying, 'UNDOCK_FAILED'::character varying, 'BIT_CHANGE_FAILED'::character varying, 'INSPECT_FAILED'::character varying, 'FASTEN_FAILED'::character varying, 'NG_EQUIPMENT_RUNNING'::character varying, 'DEVICE_FAULT'::character varying, 'INTERNAL_ERROR'::character varying, 'ORDER_REJECTED'::character varying, 'NO_RESPONSE'::character varying, 'BOLT_CHECK_FAILED'::character varying, 'STOP_REQUESTED'::character varying, 'LINK_LOST'::character varying, 'ROBOT_STOP'::character varying])::text[]))),
    CONSTRAINT task_order_order_type_check CHECK (((order_type)::text = ANY ((ARRAY['INSPECTION'::character varying, 'MAINTENANCE'::character varying, 'RETURN'::character varying])::text[]))),
    CONSTRAINT task_order_status_check CHECK (((status)::text = ANY ((ARRAY['SENT'::character varying, 'ACCEPTED'::character varying, 'REJECTED'::character varying, 'NO_RESPONSE'::character varying, 'COMPLETED'::character varying, 'FAILED'::character varying, 'CANCELLED'::character varying, 'LOST'::character varying])::text[])))
);


--
-- Name: task_order_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.task_order ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.task_order_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: task_status_change; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.task_status_change (
    id bigint NOT NULL,
    task_id bigint NOT NULL,
    changed_at timestamp with time zone NOT NULL,
    from_status character varying(20),
    to_status character varying(20) NOT NULL,
    reason character varying(30),
    CONSTRAINT task_status_change_from_status_check CHECK (((from_status)::text = ANY ((ARRAY['PENDING'::character varying, 'RUNNING'::character varying, 'HALTED'::character varying, 'COMPLETED'::character varying, 'ABORTED'::character varying, 'DISMISSED'::character varying, 'ESCALATED'::character varying])::text[]))),
    CONSTRAINT task_status_change_reason_check CHECK (((reason)::text = ANY ((ARRAY['NAV_FAILED'::character varying, 'DOCK_FAILED'::character varying, 'UNDOCK_FAILED'::character varying, 'BIT_CHANGE_FAILED'::character varying, 'INSPECT_FAILED'::character varying, 'FASTEN_FAILED'::character varying, 'NG_EQUIPMENT_RUNNING'::character varying, 'DEVICE_FAULT'::character varying, 'INTERNAL_ERROR'::character varying, 'ORDER_REJECTED'::character varying, 'NO_RESPONSE'::character varying, 'BOLT_CHECK_FAILED'::character varying, 'STOP_REQUESTED'::character varying, 'LINK_LOST'::character varying, 'ROBOT_STOP'::character varying])::text[]))),
    CONSTRAINT task_status_change_to_status_check CHECK (((to_status)::text = ANY ((ARRAY['PENDING'::character varying, 'RUNNING'::character varying, 'HALTED'::character varying, 'COMPLETED'::character varying, 'ABORTED'::character varying, 'DISMISSED'::character varying, 'ESCALATED'::character varying])::text[])))
);


--
-- Name: task_status_change_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.task_status_change ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.task_status_change_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: task_step; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.task_step (
    id bigint NOT NULL,
    task_id bigint NOT NULL,
    seq integer NOT NULL,
    step character varying(20) NOT NULL,
    status character varying(20) NOT NULL,
    attempt integer DEFAULT 0 NOT NULL,
    order_type character varying(20) NOT NULL,
    params jsonb NOT NULL,
    CONSTRAINT task_step_order_type_check CHECK (((order_type)::text = ANY ((ARRAY['INSPECTION'::character varying, 'MAINTENANCE'::character varying, 'RETURN'::character varying])::text[]))),
    CONSTRAINT task_step_status_check CHECK (((status)::text = ANY ((ARRAY['PENDING'::character varying, 'RUNNING'::character varying, 'SUCCEEDED'::character varying, 'FAILED'::character varying, 'STOPPED'::character varying])::text[]))),
    CONSTRAINT task_step_step_check CHECK (((step)::text = ANY ((ARRAY['NAVIGATE'::character varying, 'DOCK'::character varying, 'CHECK_BOLT'::character varying, 'CHANGE_BIT'::character varying, 'FASTEN'::character varying, 'UNDOCK'::character varying])::text[])))
);


--
-- Name: task_step_attempt; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.task_step_attempt (
    id bigint NOT NULL,
    task_step_id bigint NOT NULL,
    attempt integer NOT NULL,
    outcome character varying(20),
    retries integer,
    failure_code character varying(30),
    detail character varying(500),
    halt_reason character varying(30),
    started_at timestamp with time zone,
    finished_at timestamp with time zone,
    received_at timestamp with time zone,
    halted_at timestamp with time zone,
    task_order_id bigint NOT NULL,
    bit_id character varying(20),
    CONSTRAINT task_step_attempt_failure_code_check CHECK (((failure_code)::text = ANY ((ARRAY['NAV_FAILED'::character varying, 'DOCK_FAILED'::character varying, 'UNDOCK_FAILED'::character varying, 'BIT_CHANGE_FAILED'::character varying, 'INSPECT_FAILED'::character varying, 'FASTEN_FAILED'::character varying, 'NG_EQUIPMENT_RUNNING'::character varying, 'DEVICE_FAULT'::character varying, 'INTERNAL_ERROR'::character varying, 'ORDER_REJECTED'::character varying, 'NO_RESPONSE'::character varying, 'BOLT_CHECK_FAILED'::character varying, 'STOP_REQUESTED'::character varying, 'LINK_LOST'::character varying, 'ROBOT_STOP'::character varying])::text[]))),
    CONSTRAINT task_step_attempt_halt_reason_check CHECK (((halt_reason)::text = ANY ((ARRAY['NAV_FAILED'::character varying, 'DOCK_FAILED'::character varying, 'UNDOCK_FAILED'::character varying, 'BIT_CHANGE_FAILED'::character varying, 'INSPECT_FAILED'::character varying, 'FASTEN_FAILED'::character varying, 'NG_EQUIPMENT_RUNNING'::character varying, 'DEVICE_FAULT'::character varying, 'INTERNAL_ERROR'::character varying, 'ORDER_REJECTED'::character varying, 'NO_RESPONSE'::character varying, 'BOLT_CHECK_FAILED'::character varying, 'STOP_REQUESTED'::character varying, 'LINK_LOST'::character varying, 'ROBOT_STOP'::character varying])::text[]))),
    CONSTRAINT task_step_attempt_outcome_check CHECK (((outcome)::text = ANY ((ARRAY['SUCCEEDED'::character varying, 'FAILED'::character varying])::text[])))
);


--
-- Name: task_step_attempt_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.task_step_attempt ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.task_step_attempt_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: task_step_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.task_step ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.task_step_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: vibration_sample; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.vibration_sample (
    equipment_id character varying(50) NOT NULL,
    measured_at timestamp with time zone NOT NULL,
    sensor_id character varying(20) NOT NULL,
    source character varying(10) NOT NULL,
    level character varying(10),
    shaft_rps double precision NOT NULL,
    direction character varying(1) NOT NULL,
    features jsonb NOT NULL,
    received_at timestamp with time zone NOT NULL,
    CONSTRAINT vibration_sample_direction_check CHECK (((direction)::text = ANY ((ARRAY['+'::character varying, '-'::character varying])::text[]))),
    CONSTRAINT vibration_sample_level_check CHECK (((level)::text = ANY ((ARRAY['NORMAL'::character varying, 'WARNING'::character varying, 'CRITICAL'::character varying])::text[]))),
    CONSTRAINT vibration_sample_source_check CHECK (((source)::text = ANY ((ARRAY['REAL'::character varying, 'MOCK'::character varying, 'SIM'::character varying])::text[])))
);


--
-- Data for Name: anomaly_event; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.anomaly_event (id, equipment_id, external_id, level, source, detail, disposition, detected_at, received_at, cleared_at) FROM stdin;
\.


--
-- Data for Name: app_user; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.app_user (id, gitlab_username, gitlab_user_id, display_name, role, enabled, created_at) FROM stdin;
\.


--
-- Data for Name: equipment; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.equipment (id, name, location, active, created_at) FROM stdin;
\.


--
-- Data for Name: equipment_target; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.equipment_target (equipment_id, target_id, target_type, description) FROM stdin;
\.


--
-- Data for Name: flyway_schema_history; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.flyway_schema_history (installed_rank, version, description, type, script, checksum, installed_by, installed_on, execution_time, success) FROM stdin;
1	1	init	SQL	V1__init.sql	1962279949	a201	2026-11-18 14:13:00.741043	8	t
2	2	create task tables	SQL	V2__create_task_tables.sql	1235749128	a201	2026-11-18 14:13:00.78103	31	t
3	3	protocol v02 task tables	SQL	V3__protocol_v02_task_tables.sql	-1610790650	a201	2026-11-18 14:13:00.842985	34	t
4	4	received robot event	SQL	V4__received_robot_event.sql	421803715	a201	2026-11-18 14:13:00.897804	8	t
5	5	task review inspection	SQL	V5__task_review_inspection.sql	-1962240027	a201	2026-11-18 14:13:00.919512	7	t
6	6	operator action	SQL	V6__operator_action.sql	1994542819	a201	2026-11-18 14:13:00.938443	9	t
7	7	robot event and order sync	SQL	V7__robot_event_and_order_sync.sql	-1128056770	a201	2026-11-18 14:13:00.962298	12	t
8	8	app user	SQL	V8__app_user.sql	-704413863	a201	2026-11-18 14:13:00.986473	6	t
9	9	equipment vibration anomaly	SQL	V9__equipment_vibration_anomaly.sql	-1802209925	a201	2026-11-18 14:13:01.00604	19	t
10	10	task intervention	SQL	V10__task_intervention.sql	-280314896	a201	2026-11-18 14:13:01.037406	7	t
11	11	task equipment anomaly fk	SQL	V11__task_equipment_anomaly_fk.sql	-1670518011	a201	2026-11-18 14:13:01.056668	10	t
12	12	who did it	SQL	V12__who_did_it.sql	1510672664	a201	2026-11-18 14:13:01.079549	10	t
13	13	operator approval	SQL	V13__operator_approval.sql	817546508	a201	2026-11-18 14:13:01.104365	8	t
\.


--
-- Data for Name: operator_action; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.operator_action (id, task_id, action, result, order_id, reject_reason, requested_at, responded_at, source, user_id) FROM stdin;
\.


--
-- Data for Name: received_robot_event; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.received_robot_event (event_id, robot_id, order_id, type, received_at, held_payload) FROM stdin;
\.


--
-- Data for Name: robot_event; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.robot_event (id, robot_id, task_id, type, detail, occurred_at, received_at) FROM stdin;
\.


--
-- Data for Name: task; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.task (id, robot_id, equipment_id, anomaly_event_id, status, halt_reason, created_at, started_at, finished_at, version, inspection_verdict, review_passed, review_note, reviewed_at, inspection_resolved_at, inspection_note, reviewed_by, inspection_resolved_by, approval_required, server_stage, server_stage_started_at, approval_approved, approval_note, approval_decided_at, approval_decided_by) FROM stdin;
\.


--
-- Data for Name: task_bolt; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.task_bolt (id, task_id, bolt_id, registered, bit_id, torque_mark, robot_verdict, evidence_url, inspected_at, fasten_result, revolutions, stop_reason, fastened_at, recheck_verdict) FROM stdin;
\.


--
-- Data for Name: task_intervention; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.task_intervention (id, task_id, phase, step_seq, type, note, recorded_at, recorded_by) FROM stdin;
\.


--
-- Data for Name: task_order; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.task_order (id, task_id, order_id, order_type, first_step_seq, last_step_seq, status, reject_reason, failure_code, sent_at, accepted_at, finished_at) FROM stdin;
\.


--
-- Data for Name: task_status_change; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.task_status_change (id, task_id, changed_at, from_status, to_status, reason) FROM stdin;
\.


--
-- Data for Name: task_step; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.task_step (id, task_id, seq, step, status, attempt, order_type, params) FROM stdin;
\.


--
-- Data for Name: task_step_attempt; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.task_step_attempt (id, task_step_id, attempt, outcome, retries, failure_code, detail, halt_reason, started_at, finished_at, received_at, halted_at, task_order_id, bit_id) FROM stdin;
\.


--
-- Data for Name: vibration_sample; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.vibration_sample (equipment_id, measured_at, sensor_id, source, level, shaft_rps, direction, features, received_at) FROM stdin;
\.


--
-- Name: anomaly_event_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.anomaly_event_id_seq', 1, false);


--
-- Name: app_user_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.app_user_id_seq', 1, false);


--
-- Name: operator_action_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.operator_action_id_seq', 1, false);


--
-- Name: robot_event_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.robot_event_id_seq', 1, false);


--
-- Name: task_bolt_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.task_bolt_id_seq', 1, false);


--
-- Name: task_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.task_id_seq', 1, false);


--
-- Name: task_intervention_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.task_intervention_id_seq', 1, false);


--
-- Name: task_order_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.task_order_id_seq', 1, false);


--
-- Name: task_status_change_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.task_status_change_id_seq', 1, false);


--
-- Name: task_step_attempt_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.task_step_attempt_id_seq', 1, false);


--
-- Name: task_step_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.task_step_id_seq', 1, false);


--
-- Name: anomaly_event anomaly_event_external_id_uk; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.anomaly_event
    ADD CONSTRAINT anomaly_event_external_id_uk UNIQUE (external_id);


--
-- Name: anomaly_event anomaly_event_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.anomaly_event
    ADD CONSTRAINT anomaly_event_pkey PRIMARY KEY (id);


--
-- Name: app_user app_user_gitlab_user_id_uk; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.app_user
    ADD CONSTRAINT app_user_gitlab_user_id_uk UNIQUE (gitlab_user_id);


--
-- Name: app_user app_user_gitlab_username_uk; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.app_user
    ADD CONSTRAINT app_user_gitlab_username_uk UNIQUE (gitlab_username);


--
-- Name: app_user app_user_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.app_user
    ADD CONSTRAINT app_user_pkey PRIMARY KEY (id);


--
-- Name: equipment equipment_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.equipment
    ADD CONSTRAINT equipment_pkey PRIMARY KEY (id);


--
-- Name: equipment_target equipment_target_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.equipment_target
    ADD CONSTRAINT equipment_target_pkey PRIMARY KEY (equipment_id, target_id);


--
-- Name: flyway_schema_history flyway_schema_history_pk; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.flyway_schema_history
    ADD CONSTRAINT flyway_schema_history_pk PRIMARY KEY (installed_rank);


--
-- Name: operator_action operator_action_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.operator_action
    ADD CONSTRAINT operator_action_pkey PRIMARY KEY (id);


--
-- Name: received_robot_event received_robot_event_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.received_robot_event
    ADD CONSTRAINT received_robot_event_pkey PRIMARY KEY (event_id);


--
-- Name: robot_event robot_event_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.robot_event
    ADD CONSTRAINT robot_event_pkey PRIMARY KEY (id);


--
-- Name: task task_anomaly_event_uk; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.task
    ADD CONSTRAINT task_anomaly_event_uk UNIQUE (anomaly_event_id);


--
-- Name: task_bolt task_bolt_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.task_bolt
    ADD CONSTRAINT task_bolt_pkey PRIMARY KEY (id);


--
-- Name: task_bolt task_bolt_uk; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.task_bolt
    ADD CONSTRAINT task_bolt_uk UNIQUE (task_id, bolt_id);


--
-- Name: task_intervention task_intervention_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.task_intervention
    ADD CONSTRAINT task_intervention_pkey PRIMARY KEY (id);


--
-- Name: task_order task_order_order_id_uk; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.task_order
    ADD CONSTRAINT task_order_order_id_uk UNIQUE (order_id);


--
-- Name: task_order task_order_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.task_order
    ADD CONSTRAINT task_order_pkey PRIMARY KEY (id);


--
-- Name: task task_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.task
    ADD CONSTRAINT task_pkey PRIMARY KEY (id);


--
-- Name: task_status_change task_status_change_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.task_status_change
    ADD CONSTRAINT task_status_change_pkey PRIMARY KEY (id);


--
-- Name: task_step_attempt task_step_attempt_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.task_step_attempt
    ADD CONSTRAINT task_step_attempt_pkey PRIMARY KEY (id);


--
-- Name: task_step_attempt task_step_attempt_uk; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.task_step_attempt
    ADD CONSTRAINT task_step_attempt_uk UNIQUE (task_step_id, attempt);


--
-- Name: task_step task_step_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.task_step
    ADD CONSTRAINT task_step_pkey PRIMARY KEY (id);


--
-- Name: task_step task_step_seq_uk; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.task_step
    ADD CONSTRAINT task_step_seq_uk UNIQUE (task_id, seq);


--
-- Name: vibration_sample vibration_sample_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vibration_sample
    ADD CONSTRAINT vibration_sample_pkey PRIMARY KEY (equipment_id, measured_at, sensor_id);


--
-- Name: anomaly_event_equipment_detected_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX anomaly_event_equipment_detected_idx ON public.anomaly_event USING btree (equipment_id, detected_at DESC);


--
-- Name: flyway_schema_history_s_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX flyway_schema_history_s_idx ON public.flyway_schema_history USING btree (success);


--
-- Name: operator_action_pending_resume_uk; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX operator_action_pending_resume_uk ON public.operator_action USING btree (task_id) WHERE (((action)::text = 'RESUME'::text) AND ((result)::text = 'PENDING'::text));


--
-- Name: operator_action_task_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX operator_action_task_idx ON public.operator_action USING btree (task_id, requested_at);


--
-- Name: received_robot_event_held_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX received_robot_event_held_idx ON public.received_robot_event USING btree (received_at) WHERE (held_payload IS NOT NULL);


--
-- Name: received_robot_event_order_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX received_robot_event_order_idx ON public.received_robot_event USING btree (order_id);


--
-- Name: robot_event_robot_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX robot_event_robot_idx ON public.robot_event USING btree (robot_id, occurred_at DESC);


--
-- Name: task_in_progress_robot_uk; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX task_in_progress_robot_uk ON public.task USING btree (robot_id) WHERE ((status)::text = ANY ((ARRAY['RUNNING'::character varying, 'HALTED'::character varying])::text[]));


--
-- Name: task_intervention_task_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX task_intervention_task_idx ON public.task_intervention USING btree (task_id);


--
-- Name: task_order_task_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX task_order_task_idx ON public.task_order USING btree (task_id, sent_at);


--
-- Name: task_status_change_task_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX task_status_change_task_idx ON public.task_status_change USING btree (task_id, changed_at);


--
-- Name: task_step_attempt_task_order_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX task_step_attempt_task_order_idx ON public.task_step_attempt USING btree (task_order_id);


--
-- Name: task_unfinished_equipment_uk; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX task_unfinished_equipment_uk ON public.task USING btree (equipment_id) WHERE ((status)::text = ANY ((ARRAY['PENDING'::character varying, 'RUNNING'::character varying, 'HALTED'::character varying])::text[]));


--
-- Name: anomaly_event anomaly_event_equipment_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.anomaly_event
    ADD CONSTRAINT anomaly_event_equipment_id_fkey FOREIGN KEY (equipment_id) REFERENCES public.equipment(id);


--
-- Name: equipment_target equipment_target_equipment_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.equipment_target
    ADD CONSTRAINT equipment_target_equipment_id_fkey FOREIGN KEY (equipment_id) REFERENCES public.equipment(id);


--
-- Name: operator_action operator_action_order_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.operator_action
    ADD CONSTRAINT operator_action_order_id_fkey FOREIGN KEY (order_id) REFERENCES public.task_order(order_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: operator_action operator_action_task_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.operator_action
    ADD CONSTRAINT operator_action_task_id_fkey FOREIGN KEY (task_id) REFERENCES public.task(id);


--
-- Name: operator_action operator_action_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.operator_action
    ADD CONSTRAINT operator_action_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.app_user(id);


--
-- Name: robot_event robot_event_task_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.robot_event
    ADD CONSTRAINT robot_event_task_id_fkey FOREIGN KEY (task_id) REFERENCES public.task(id);


--
-- Name: task task_anomaly_event_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.task
    ADD CONSTRAINT task_anomaly_event_fk FOREIGN KEY (anomaly_event_id) REFERENCES public.anomaly_event(id);


--
-- Name: task task_approval_decided_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.task
    ADD CONSTRAINT task_approval_decided_by_fkey FOREIGN KEY (approval_decided_by) REFERENCES public.app_user(id);


--
-- Name: task_bolt task_bolt_task_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.task_bolt
    ADD CONSTRAINT task_bolt_task_id_fkey FOREIGN KEY (task_id) REFERENCES public.task(id);


--
-- Name: task task_equipment_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.task
    ADD CONSTRAINT task_equipment_fk FOREIGN KEY (equipment_id) REFERENCES public.equipment(id);


--
-- Name: task task_inspection_resolved_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.task
    ADD CONSTRAINT task_inspection_resolved_by_fkey FOREIGN KEY (inspection_resolved_by) REFERENCES public.app_user(id);


--
-- Name: task_intervention task_intervention_recorded_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.task_intervention
    ADD CONSTRAINT task_intervention_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES public.app_user(id);


--
-- Name: task_intervention task_intervention_task_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.task_intervention
    ADD CONSTRAINT task_intervention_task_id_fkey FOREIGN KEY (task_id) REFERENCES public.task(id);


--
-- Name: task_order task_order_task_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.task_order
    ADD CONSTRAINT task_order_task_id_fkey FOREIGN KEY (task_id) REFERENCES public.task(id);


--
-- Name: task task_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.task
    ADD CONSTRAINT task_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES public.app_user(id);


--
-- Name: task_status_change task_status_change_task_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.task_status_change
    ADD CONSTRAINT task_status_change_task_id_fkey FOREIGN KEY (task_id) REFERENCES public.task(id);


--
-- Name: task_step_attempt task_step_attempt_task_order_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.task_step_attempt
    ADD CONSTRAINT task_step_attempt_task_order_id_fkey FOREIGN KEY (task_order_id) REFERENCES public.task_order(id);


--
-- Name: task_step_attempt task_step_attempt_task_step_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.task_step_attempt
    ADD CONSTRAINT task_step_attempt_task_step_id_fkey FOREIGN KEY (task_step_id) REFERENCES public.task_step(id);


--
-- Name: task_step task_step_task_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.task_step
    ADD CONSTRAINT task_step_task_id_fkey FOREIGN KEY (task_id) REFERENCES public.task(id);


--
-- Name: vibration_sample vibration_sample_equipment_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vibration_sample
    ADD CONSTRAINT vibration_sample_equipment_id_fkey FOREIGN KEY (equipment_id) REFERENCES public.equipment(id);


--
-- PostgreSQL database dump complete
--

\unrestrict a201exec

