package cn.wym.wander.plan.dto;

import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@NoArgsConstructor
public class Result<T> {
    private boolean success;
    private int code;
    private String message;
    private T data;

    /** Full constructor. */
    public Result(boolean success, int code, String message, T data) {
        this.success = success;
        this.code = code;
        this.message = message;
        this.data = data;
    }

    /** Backward-compat 3-arg constructor (infers success from code). */
    public Result(int code, String message, T data) {
        this.success = (code == 0 || code == 200);
        this.code = code;
        this.message = message;
        this.data = data;
    }

    public static <T> Result<T> success(T data) {
        return new Result<>(0, "success", data);
    }

    /** Returns {success:true, code:200, message:null, data:data} – used by classic-plan detail. */
    public static <T> Result<T> ok(T data) {
        return new Result<>(true, 200, null, data);
    }

    public static <T> Result<T> error(int code, String message) {
        return new Result<>(code, message, null);
    }
}
